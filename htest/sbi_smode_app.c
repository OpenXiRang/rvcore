#include <stdint.h>

#define UART_TX    (*(volatile uint32_t *)0x10000000u)
#define SIM_EXIT   (*(volatile uint32_t *)0x10000004u)
#define MTIMECMP_L (*(volatile uint32_t *)0x02004000u)
#define MTIMECMP_H (*(volatile uint32_t *)0x02004004u)
#define MTIME_L    (*(volatile uint32_t *)0x0200BFF8u)

static volatile uint32_t g_timer_fired = 0;
static volatile uint32_t g_bp_fired = 0;

static uint32_t pt_l1[1024] __attribute__((aligned(4096)));
static uint32_t pt_l0[1024] __attribute__((aligned(4096)));

extern void m_trap_entry(void);
extern void s_trap_entry(void);

static inline uint32_t sbi_call(uint32_t eid, uint32_t fid, uint32_t a0, uint32_t a1) {
    register uint32_t r_a0 asm("a0") = a0;
    register uint32_t r_a1 asm("a1") = a1;
    register uint32_t r_a6 asm("a6") = fid;
    register uint32_t r_a7 asm("a7") = eid;
    asm volatile("ecall" : "+r"(r_a0), "+r"(r_a1) : "r"(r_a6), "r"(r_a7) : "memory");
    return r_a1;
}

static void sbi_puts(const char *s) {
    while (*s) {
        sbi_call(1, 0, (uint32_t)(uint8_t)*s++, 0);
    }
}

void m_trap_handler(uint32_t *regs) {
    uint32_t mcause, mepc;
    asm volatile("csrr %0, mcause" : "=r"(mcause));
    asm volatile("csrr %0, mepc" : "=r"(mepc));
    if (mcause == 9u) {
        uint32_t a0 = regs[8];
        uint32_t a1 = regs[9];
        uint32_t a7 = regs[15];
        if (a7 == 1u) {
            UART_TX = a0 & 0xFFu;
            regs[8] = 0;
        } else if (a7 == 0x10u) {
            regs[8] = 0;
            regs[9] = 0x00020000u;
        } else if (a7 == 0x54494D45u) {
            MTIMECMP_H = 0xFFFFFFFFu;
            MTIMECMP_L = a0;
            MTIMECMP_H = a1;
            uint32_t mie;
            asm volatile("csrr %0, mie" : "=r"(mie));
            asm volatile("csrw mie, %0" :: "r"(mie | (1u << 7)));
            regs[8] = 0;
        } else if (a7 == 8u) {
            UART_TX = '0' + (a0 & 0xFu);
            SIM_EXIT = 1u;
        }
        asm volatile("csrw mepc, %0" :: "r"(mepc + 4u));
    } else if (mcause == 0x80000007u) {
        g_timer_fired = 1u;
        MTIMECMP_L = 0xFFFFFFFFu;
        MTIMECMP_H = 0xFFFFFFFFu;
        uint32_t mie;
        asm volatile("csrr %0, mie" : "=r"(mie));
        asm volatile("csrw mie, %0" :: "r"(mie & ~(1u << 7)));
    } else if (mcause == 3u) {
        g_bp_fired = 1u;
        asm volatile("csrw tdata1, zero");
    } else {
        UART_TX = '!';
        UART_TX = '0' + (mcause & 0xFu);
        SIM_EXIT = 1u;
    }
}

static void smode_entry(void) {
    uint32_t ver = sbi_call(0x10u, 0, 0, 0);
    if (ver != 0x00020000u) sbi_call(8u, 0, 1, 0);

    asm volatile("csrw stvec, %0" :: "r"((uint32_t)s_trap_entry));

    pt_l1[0x80000000u >> 22] = ((0x80000000u >> 12) << 10) | 0xCFu;
    pt_l1[0x10000000u >> 22] = ((0x10000000u >> 12) << 10) | 0xC7u;
    pt_l1[0x02000000u >> 22] = ((0x02000000u >> 12) << 10) | 0xC7u;
    pt_l0[0] = ((0x80020000u >> 12) << 10) | 0xC7u;
    pt_l1[0xC0000000u >> 22] = (((uint32_t)pt_l0 >> 12) << 10) | 0x01u;

    uint32_t satp_val = (1u << 31) | ((uint32_t)pt_l1 >> 12);
    asm volatile("csrw satp, %0\n\tsfence.vma" :: "r"(satp_val) : "memory");

    volatile uint32_t *va = (volatile uint32_t *)0xC0000000u;
    volatile uint32_t *pa = (volatile uint32_t *)0x80020000u;
    *va = 0xCAFE1234u;
    if (*pa != 0xCAFE1234u) sbi_call(8u, 0, 2, 0);

    va[1] = 10u;
    uint32_t old;
    asm volatile("amoadd.w %0, %2, (%1)" : "=r"(old) : "r"(&va[1]), "r"(32u) : "memory");
    if (old != 10u || va[1] != 42u) sbi_call(8u, 0, 3, 0);
    uint32_t lr_val, sc_err;
    asm volatile(
        "lr.w %0, (%2)\n\t"
        "addi %0, %0, 8\n\t"
        "sc.w %1, %0, (%2)"
        : "=&r"(lr_val), "=&r"(sc_err) : "r"(&va[1]) : "memory"
    );
    if (sc_err != 0u || va[1] != 50u) sbi_call(8u, 0, 4, 0);

    register uint32_t cbo_p asm("a0") = 0xC0000000u;
    asm volatile(".word 0x0015200F\n\t.word 0x0025200F\n\t.word 0x0005200F" :: "r"(cbo_p) : "memory");

    uint32_t now = MTIME_L;
    sbi_call(0x54494D45u, 0, now + 40u, 0);
    while (!g_timer_fired) {
        asm volatile("nop");
    }

    if (!g_bp_fired) sbi_call(8u, 0, 5, 0);

    sbi_puts("SBI_SMODE_RVCORE_RTL_PASS\n");
    sbi_call(8u, 0, 0, 0);
}

void m_main(void) {
    asm volatile("csrw pmpaddr0, %0" :: "r"(0xFFFFFFFFu));
    asm volatile("csrw pmpcfg0, %0" :: "r"(0x1Fu));
    asm volatile("csrw menvcfg, %0" :: "r"(0x70u));
    asm volatile("csrw senvcfg, %0" :: "r"(0x70u));
    asm volatile("csrw mtvec, %0" :: "r"((uint32_t)m_trap_entry));
    asm volatile("csrw tselect, zero");
    asm volatile("csrw tdata2, %0" :: "r"((uint32_t)smode_entry));
    asm volatile("csrw tdata1, %0" :: "r"(0x20000054u));

    uint32_t mstatus;
    asm volatile("csrr %0, mstatus" : "=r"(mstatus));
    mstatus = (mstatus & ~(3u << 11)) | (1u << 11) | (1u << 3);
    asm volatile("csrw mstatus, %0" :: "r"(mstatus));
    asm volatile("csrw mepc, %0" :: "r"((uint32_t)smode_entry));
    asm volatile("mret");
}
