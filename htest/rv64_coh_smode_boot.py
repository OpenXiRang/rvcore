#!/usr/bin/env python3
"""End-to-end verification of coherent RV64 RvCohTile (CoreSocketC):
- 3-level Sv39 hardware PTW + TLB + RO Store Page Fault (scause=15, stval) + sret recovery
- 2-way L1 D$ misses + dirty evictions + CohManager Acquire/Release/Grant/GrantAck
- Uncached MMIO MemManager + Supervisor Timer IRQ (scause=0x8000000000000005)
- Active RoCC custom-0 slot (0x0B) + Debug RegTarget halt/GPR readback
- Lockstep signature verification against Spike (rv64ima_zicsr) + real PTW permission mutation kill.
"""
from __future__ import annotations

import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPOS = ROOT.parent
XRABI = REPOS / "xrabi" / "hwsrc"
BSV = ROOT / "hwsrc" / "RvCohTile.bsv"
SPIKE = Path(shutil.which("spike") or str(Path.home() / "tools/spike/bin/spike"))
GCC = "riscv64-unknown-elf-gcc"
OBJCOPY = "riscv64-unknown-elf-objcopy"

START_S = r"""
.section .text.init
.globl _start
.globl s_trap_entry
_start:
    # M-mode boot: delegate exceptions (incl. 12,13,15) and S-timer IRQ (bit 5) to S-mode
    li   t0, 0x0000F5FF
    csrw medeleg, t0
    li   t0, 0x00000222
    csrw mideleg, t0
    # Configure stvec to S-mode trap entry
    la   t0, s_trap_entry
    csrw stvec, t0
    # Prepare MRET to S-mode (MPP = 01 at bits 12:11)
    li   t0, (1 << 11)
    csrw mstatus, t0
    la   t0, s_main
    csrw mepc, t0
    # Set stack pointer in RAM (0x8000F000)
    li   sp, 0x8000F000
    mret

.align 4
s_trap_entry:
    # Minimal S-mode trap handler preserving a0-a4, t0-t3 on stack
    addi sp, sp, -64
    sd   t0, 0(sp)
    sd   t1, 8(sp)
    sd   t2, 16(sp)
    sd   t3, 24(sp)
    csrr t0, scause
    blt  t0, zero, 1f
    # Synchronous exception (expect scause == 15 Store Page Fault)
    li   t1, 0x80022000
    ld   t2, 0(t1)       # pf_count
    addi t2, t2, 1
    sd   t2, 0(t1)
    sd   t0, 8(t1)       # last_scause
    csrr t3, stval
    sd   t3, 16(t1)      # last_stval
    # Skip faulting 4-byte store instruction
    csrr t2, sepc
    addi t2, t2, 4
    csrw sepc, t2
    j    2f
1:
    # Interrupt (expect scause == 0x8000000000000005)
    li   t1, 0x80022000
    ld   t2, 24(t1)      # irq_count
    addi t2, t2, 1
    sd   t2, 24(t1)
    sd   t0, 32(t1)      # last_irq_scause
    # Ack/clear external timer IRQ via MMIO 0x10000008 = 0
    li   t3, 0x10000008
    sd   zero, 0(t3)
2:
    ld   t0, 0(sp)
    ld   t1, 8(sp)
    ld   t2, 16(sp)
    ld   t3, 24(sp)
    addi sp, sp, 64
    sret
"""

KERNEL_C = r"""
#include <stdint.h>

#define PT_L2 ((volatile uint64_t *)0x80010000ULL)
#define PT_L1 ((volatile uint64_t *)0x80011000ULL)
#define PT_L0_CODE ((volatile uint64_t *)0x80012000ULL)
#define PT_L0_DATA ((volatile uint64_t *)0x80013000ULL)
#define PT_L1_LOW  ((volatile uint64_t *)0x80014000ULL)
#define PT_L0_MMIO ((volatile uint64_t *)0x80015000ULL)

#define TRAP_LOG   ((volatile uint64_t *)0x80022000ULL)
#define VA_RW_DATA ((volatile uint64_t *)0x40000000ULL)
#define VA_RO_DATA ((volatile uint64_t *)0x40001000ULL)
#define MMIO_SIG   ((volatile uint64_t *)0x10000000ULL)
#define MMIO_IRQ   ((volatile uint64_t *)0x10000008ULL)
#define HTIF_TOHOST ((volatile uint64_t *)0x80003000ULL)

static inline uint64_t pte_ptr(uint64_t pa) {
    return ((pa >> 12) << 10) | 0x1ULL;
}
static inline uint64_t pte_leaf(uint64_t pa, uint64_t flags) {
    return ((pa >> 12) << 10) | flags;
}

static inline void setup_sv39(void) {
    for (int i = 0; i < 512; i++) {
        PT_L2[i] = 0; PT_L1[i] = 0; PT_L0_CODE[i] = 0;
        PT_L0_DATA[i] = 0; PT_L1_LOW[i] = 0; PT_L0_MMIO[i] = 0;
    }
    // L2[2] covers 0x8000_0000..0xBFFF_FFFF -> PT_L1
    PT_L2[2] = pte_ptr(0x80011000ULL);
    // L1[0] covers 0x8000_0000..0x801F_FFFF -> PT_L0_CODE (identity map 40 x 4KB pages: 0x80000000..0x80027FFF)
    PT_L1[0] = pte_ptr(0x80012000ULL);
    for (uint64_t p = 0; p < 40; p++) {
        PT_L0_CODE[p] = pte_leaf(0x80000000ULL + (p << 12), 0xCFULL); // V|R|W|X|A|D
    }

    // L2[1] covers 0x4000_0000..0x7FFF_FFFF -> PT_L1_LOW -> PT_L0_DATA
    PT_L2[1] = pte_ptr(0x80014000ULL);
    PT_L1_LOW[0] = pte_ptr(0x80013000ULL);
    // VA 0x4000_0000 -> PA 0x8002_0000 (RW, V|R|W|A|D = 0xC7)
    PT_L0_DATA[0] = pte_leaf(0x80020000ULL, 0xC7ULL);
    // VA 0x4000_1000 -> PA 0x8002_1000 (RO, V|R|A|D = 0xC3, W=0!)
    PT_L0_DATA[1] = pte_leaf(0x80021000ULL, 0xC3ULL);

    // L2[0] covers 0x0000_0000..0x3FFF_FFFF -> 1GiB? Use L1/L0 for 0x1000_0000 MMIO
    // L2[0] -> 1 GiB leaf at 0x0000_0000 (V|R|W|A|D = 0xC7) covers 0x1000_0000 cleanly!
    PT_L2[0] = pte_leaf(0x00000000ULL, 0xC7ULL);

    uint64_t satp_val = (8ULL << 60) | (0x80010000ULL >> 12);
    __asm__ volatile("csrw satp, %0\nsfence.vma" :: "r"(satp_val) : "memory");
}

void s_main(void) {
    for (int i = 0; i < 6; i++) TRAP_LOG[i] = 0;
    *(volatile uint64_t *)0x80021000ULL = 0x1122334455667788ULL;

    setup_sv39();

    // 1. Cached virtual-memory array workload spanning 24 cache lines (forces 2-way L1D misses & dirty evictions!)
    for (uint64_t i = 0; i < 24; i++) {
        VA_RW_DATA[i] = (i * 0x10001ULL) ^ 0xA5A55A5AULL;
    }
    uint64_t sum = 0;
    for (uint64_t i = 0; i < 24; i++) {
        sum += VA_RW_DATA[i];
    }
    // 2. Atomic AMOADD.D through virtual memory + coherent cache
    uint64_t addend = 0x1234ULL;
    uint64_t old_val = 0;
    __asm__ volatile("amoadd.d %0, %2, (%1)" : "=r"(old_val) : "r"(&VA_RW_DATA[0]), "r"(addend) : "memory");
    uint64_t after_amo = VA_RW_DATA[0];

    // 3. Read from RO page succeeds; write to RO page MUST trigger Store Page Fault (scause=15, stval=0x40001000)
    uint64_t ro_val = VA_RO_DATA[0];
    __asm__ volatile(
        ".option push\n"
        ".option norvc\n"
        "sd %0, 0(%1)\n"
        ".option pop\n"
        :: "r"(0xDEADBEEFULL), "r"(VA_RO_DATA) : "memory"
    );
    uint64_t ro_after = VA_RO_DATA[0];

    // Combine Spike-verifiable architectural digest
    uint64_t core_sig = sum ^ old_val ^ after_amo ^ ro_val ^ ro_after ^ TRAP_LOG[0] ^ (TRAP_LOG[1] << 8) ^ TRAP_LOG[2];

#ifdef FOR_RTL
    // 4. Supervisor Timer IRQ test (enable sie.STIE + sstatus.SIE, trigger TB extIrq via MMIO)
    __asm__ volatile("csrs sie, %0\ncsrs sstatus, %1" :: "r"(1ULL << 5), "r"(1ULL << 1));
    *MMIO_IRQ = 1ULL;
    for (volatile int k = 0; k < 8; k++) { __asm__ volatile("nop"); }

    // 5. RoCC custom-0 slot instruction (opcode=0x0B, funct3=7 [xd=1,xs1=1,xs2=1], funct7=1)
    uint64_t r_a = 0xCAFEBABE00001111ULL;
    uint64_t r_b = 0x0000000012345678ULL;
    uint64_t rocc_out = 0;
    __asm__ volatile(".insn r 0x0B, 7, 1, %0, %1, %2" : "=r"(rocc_out) : "r"(r_a), "r"(r_b));

    MMIO_SIG[0] = core_sig;
    MMIO_SIG[2] = TRAP_LOG[3]; // irq_count
    MMIO_SIG[3] = TRAP_LOG[4]; // irq_scause
    MMIO_SIG[4] = rocc_out;
    MMIO_SIG[5] = TRAP_LOG[0]; // pf_count
    MMIO_SIG[6] = TRAP_LOG[1]; // pf_scause
    MMIO_SIG[7] = TRAP_LOG[2]; // pf_stval
    // Put core_sig in x10 (a0) for Debug RegTarget GPR verification
    register uint64_t a0_out __asm__("a0") = core_sig;
    __asm__ volatile("ebreak" :: "r"(a0_out));
#else
    // For Spike golden run: publish core_sig in RAM & exit via HTIF tohost=1
    *(volatile uint64_t *)0x80022040ULL = core_sig;
    *HTIF_TOHOST = 1ULL;
#endif
    while (1) {}
}
"""

LINKER_LDS = r"""
OUTPUT_ARCH(riscv)
ENTRY(_start)
SECTIONS {
  . = 0x80000000;
  .text : { *(.text.init) *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  . = 0x80003000;
  .tohost : {
    tohost = .;
    QUAD(0);
    fromhost = .;
    QUAD(0);
  }
}
"""

CPP_TB = r"""
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <unordered_map>
#include <vector>
#include "VmkRvCohTile64.h"
#include "verilated.h"

static constexpr uint64_t RAM_BASE = 0x80000000ULL;
static constexpr size_t   RAM_BYTES = 0x40000; // 256 KB

// Unpack BSV structs (MSB-first packing):
// CohAcquire#(64,4): { addr[63:0], fromPerm[1:0], toPerm[1:0], srcId[3:0], dirty[0] } = 73 bits
// CohRelease#(64,64,4): { addr[63:0], fromPerm[1:0], toPerm[1:0], data[63:0], hasData[0], srcId[3:0] } = 137 bits
// CohGrant#(64,4): { toPerm[1:0], data[63:0], hasData[0], sinkId[3:0], err[0] } = 72 bits
// MemReq#(64,64,4): { addr[63:0], write[0], wdata[63:0], wstrb[7:0], len[7:0], size[2:0], burst[1:0], id[3:0], last[0], lock[0], amo[4:0], prot[2:0], cache[3:0] } = 168 bits
// RoccCmd#(64): { inst[31:0], rs1[63:0], rs2[63:0], rd[4:0], xd[0], xs1[0], xs2[0] } = 168 bits
// RoccResp#(64): { rd[4:0], data[63:0], err[0] } = 70 bits

static uint64_t get_bits(const uint32_t* w, int lo, int width) {
    uint64_t res = 0;
    for (int i = 0; i < width; ++i) {
        int bit = lo + i;
        if ((w[bit / 32] >> (bit % 32)) & 1U) res |= (1ULL << i);
    }
    return res;
}

static void set_bits(uint32_t* w, int words, int lo, int width, uint64_t val) {
    for (int i = 0; i < width; ++i) {
        int bit = lo + i;
        if (bit / 32 >= words) continue;
        if ((val >> i) & 1ULL) w[bit / 32] |= (1U << (bit % 32));
        else                   w[bit / 32] &= ~(1U << (bit % 32));
    }
}

int main(int argc, char** argv) {
    if (argc < 2) { std::fprintf(stderr, "usage: sim <prog.bin>\n"); return 2; }
    std::vector<uint8_t> ram(RAM_BYTES, 0);
    std::ifstream f(argv[1], std::ios::binary);
    if (!f) { std::fprintf(stderr, "cannot open %s\n", argv[1]); return 2; }
    f.read(reinterpret_cast<char*>(ram.data()), RAM_BYTES);

    auto read64 = [&](uint64_t pa) -> uint64_t {
        if (pa < RAM_BASE || pa + 8 > RAM_BASE + RAM_BYTES) return 0;
        uint64_t v = 0;
        std::memcpy(&v, &ram[pa - RAM_BASE], 8);
        return v;
    };
    auto write64 = [&](uint64_t pa, uint64_t v) {
        if (pa < RAM_BASE || pa + 8 > RAM_BASE + RAM_BYTES) return;
        std::memcpy(&ram[pa - RAM_BASE], &v, 8);
    };

    VmkRvCohTile64 dut;
    dut.CLK = 0;
    dut.RST_N = 0;
    dut.socket_mmio_ready_r = 1;
    dut.socket_mmio_resp_v = 0;
    dut.socket_coh_acqReady_r = 1;
    dut.socket_coh_probe_v = 0;
    dut.socket_coh_relReady_r = 1;
    dut.socket_coh_grant_v = 0;
    dut.socket_dbg_req_valid = 0;
    dut.socket_custom_0_cmdReady_r = 1;
    dut.socket_custom_0_resp_v = 0;
    dut.socket_custom_0_busy_b = 0;
    dut.socket_custom_0_interrupt_irq = 0;
    dut.socket_custom_1_cmdReady_r = 1;
    dut.socket_custom_1_resp_v = 0;
    dut.socket_custom_1_busy_b = 0;
    dut.socket_custom_1_interrupt_irq = 0;
    dut.socket_custom_2_cmdReady_r = 1;
    dut.socket_custom_2_resp_v = 0;
    dut.socket_custom_2_busy_b = 0;
    dut.socket_custom_2_interrupt_irq = 0;
    dut.socket_extIrq_irq = 0;

    auto tick = [&]() {
        dut.CLK = 0; dut.eval();
        dut.CLK = 1; dut.eval();
    };
    for (int i = 0; i < 4; ++i) tick();
    dut.RST_N = 1;

    uint64_t mmio_regs[16] = {0};
    bool irq_line = false;
    bool grant_pend = false;
    uint64_t grant_addr = 0;
    uint64_t grant_perm = 1;
    bool mmio_rsp_pend = false;
    uint64_t mmio_rsp_data = 0;
    bool rocc_rsp_pend = false;
    uint64_t rocc_rsp_rd = 0;
    uint64_t rocc_rsp_data = 0;

    uint64_t acq_cnt = 0, evict_cnt = 0, ptw_acq_cnt = 0, rocc_cnt = 0;

    for (int cyc = 0; cyc < 250000; ++cyc) {
        // Drive responses scheduled from previous cycle
        dut.socket_coh_grant_v = grant_pend ? 1 : 0;
        std::memset(&dut.socket_coh_grant_g[0], 0, sizeof(dut.socket_coh_grant_g));
        if (grant_pend) {
            uint64_t val = read64(grant_addr);
            // CohGrant: err[0], sinkId[4:1], hasData[5], data[69:6], toPerm[71:70]
            set_bits(&dut.socket_coh_grant_g[0], 3, 0, 1, 0);
            set_bits(&dut.socket_coh_grant_g[0], 3, 1, 4, 3);
            set_bits(&dut.socket_coh_grant_g[0], 3, 5, 1, 1);
            set_bits(&dut.socket_coh_grant_g[0], 3, 6, 64, val);
            set_bits(&dut.socket_coh_grant_g[0], 3, 70, 2, grant_perm);
        }
        grant_pend = false;

        dut.socket_mmio_resp_v = mmio_rsp_pend ? 1 : 0;
        std::memset(&dut.socket_mmio_resp_x[0], 0, sizeof(dut.socket_mmio_resp_x));
        if (mmio_rsp_pend) {
            // MemRsp#(64,4): excl[0], id[4:1], last[5], err[6], rdata[70:7]
            set_bits(&dut.socket_mmio_resp_x[0], 3, 5, 1, 1);
            set_bits(&dut.socket_mmio_resp_x[0], 3, 7, 64, mmio_rsp_data);
        }
        mmio_rsp_pend = false;

        dut.socket_custom_0_resp_v = rocc_rsp_pend ? 1 : 0;
        std::memset(&dut.socket_custom_0_resp_r[0], 0, sizeof(dut.socket_custom_0_resp_r));
        if (rocc_rsp_pend) {
            // RoccResp#(64): err[0], data[64:1], rd[69:65]
            set_bits(&dut.socket_custom_0_resp_r[0], 3, 0, 1, 0);
            set_bits(&dut.socket_custom_0_resp_r[0], 3, 1, 64, rocc_rsp_data);
            set_bits(&dut.socket_custom_0_resp_r[0], 3, 65, 5, rocc_rsp_rd);
        }
        rocc_rsp_pend = false;

        dut.socket_extIrq_irq = irq_line ? 1 : 0;

        dut.CLK = 0; dut.eval();

        // Sample outgoing requests before rising edge
        if (dut.socket_coh_relValid) {
            // CohRelease: srcId[3:0], hasData[4], data[68:5], toPerm[70:69], fromPerm[72:71], addr[136:73]
            uint64_t hasD = get_bits(&dut.socket_coh_rel[0], 4, 1);
            uint64_t data = get_bits(&dut.socket_coh_rel[0], 5, 64);
            uint64_t addr = get_bits(&dut.socket_coh_rel[0], 73, 64);
            if (hasD) {
                write64(addr, data);
                evict_cnt++;
            }
        }
        if (dut.socket_coh_acqValid) {
            // CohAcquire: dirty[0], srcId[4:1], toPerm[6:5], fromPerm[8:7], addr[72:9]
            uint64_t toPerm = get_bits(&dut.socket_coh_acq[0], 5, 2);
            uint64_t addr   = get_bits(&dut.socket_coh_acq[0], 9, 64);
            grant_pend = true;
            grant_addr = addr;
            grant_perm = toPerm;
            acq_cnt++;
            if (addr >= 0x80010000ULL && addr < 0x80016000ULL) ptw_acq_cnt++;
        }
        if (dut.socket_mmio_valid) {
            // MemReq#(64,64,4): cache[3:0], prot[6:4], amo[11:7], lock[12], last[13], id[17:14], burst[19:18], size[22:20], len[30:23], wstrb[38:31], wdata[102:39], write[103], addr[167:104]
            uint64_t wdata = get_bits(&dut.socket_mmio_req[0], 39, 64);
            uint64_t wr    = get_bits(&dut.socket_mmio_req[0], 103, 1);
            uint64_t addr  = get_bits(&dut.socket_mmio_req[0], 104, 64);
            uint64_t idx   = (addr - 0x10000000ULL) / 8;
            if (wr && idx < 16) {
                mmio_regs[idx] = wdata;
                if (addr == 0x10000008ULL) irq_line = (wdata != 0);
            }
            mmio_rsp_pend = true;
            mmio_rsp_data = (idx < 16) ? mmio_regs[idx] : 0;
        }
        if (dut.socket_custom_0_cmdValid) {
            // RoccCmd#(64): xs2[0], xs1[1], xd[2], rd[7:3], rs2[71:8], rs1[135:72], inst[167:136]
            uint64_t rd  = get_bits(&dut.socket_custom_0_cmd[0], 3, 5);
            uint64_t rs2 = get_bits(&dut.socket_custom_0_cmd[0], 8, 64);
            uint64_t rs1 = get_bits(&dut.socket_custom_0_cmd[0], 72, 64);
            rocc_rsp_pend = true;
            rocc_rsp_rd   = rd;
            rocc_rsp_data = (rs1 ^ rs2) + 0x5A5AULL;
            rocc_cnt++;
        }

        dut.CLK = 1; dut.eval();
        if (dut.halted) break;
    }

    // Exercise Debug RegTarget port to read x10 (a0) at dbg addr 0x100 + 10*8 = 0x150
    // RegReq#(12,64): wstrb[7:0], wdata[71:8], write[72], addr[84:73]
    dut.socket_dbg_req_valid = 1;
    std::memset(&dut.socket_dbg_req_r[0], 0, sizeof(dut.socket_dbg_req_r));
    set_bits(&dut.socket_dbg_req_r[0], 3, 73, 12, 0x150);
    tick();
    dut.socket_dbg_req_valid = 0;
    // RegRsp#(64): err[0], rdata[64:1]
    uint64_t dbg_a0 = get_bits(&dut.socket_dbg_rsp[0], 1, 64);

    std::printf("HALTED=%d PC=0x%016llx COMMITS=%llu ACQ=%llu PTW_ACQ=%llu EVICTS=%llu ROCC=%llu\n",
                (int)dut.halted, (unsigned long long)dut.pcOut, (unsigned long long)dut.commitCount,
                (unsigned long long)acq_cnt, (unsigned long long)ptw_acq_cnt,
                (unsigned long long)evict_cnt, (unsigned long long)rocc_cnt);
    std::printf("SIG=0x%016llx DBG_A0=0x%016llx PF_CNT=%llu PF_CAUSE=%llu PF_VA=0x%016llx IRQ_CNT=%llu IRQ_CAUSE=0x%016llx ROCC_OUT=0x%016llx\n",
                (unsigned long long)mmio_regs[0], (unsigned long long)dbg_a0,
                (unsigned long long)mmio_regs[5], (unsigned long long)mmio_regs[6],
                (unsigned long long)mmio_regs[7], (unsigned long long)mmio_regs[2],
                (unsigned long long)mmio_regs[3], (unsigned long long)mmio_regs[4]);
    return dut.halted ? 0 : 1;
}
"""


def _env() -> dict[str, str]:
    env = dict(os.environ)
    env.pop("GHCRTS", None)
    extra = [
        str(Path.home() / p)
        for p in ("tools/bsc/bin", "tools/spike/bin", "tools/oss-cad-suite/bin")
        if (Path.home() / p).is_dir()
    ]
    env["PATH"] = ":".join(extra + [env.get("PATH", "")])
    return env


def build_elf_and_bin(td: Path, for_rtl: bool) -> tuple[Path, Path]:
    tag = "rtl" if for_rtl else "spike"
    s_file = td / f"start_{tag}.S"
    c_file = td / f"kernel_{tag}.c"
    ld_file = td / f"link_{tag}.ld"
    elf = td / f"prog_{tag}.elf"
    raw = td / f"prog_{tag}.bin"
    s_file.write_text(START_S, encoding="utf-8")
    c_file.write_text(KERNEL_C, encoding="utf-8")
    ld_file.write_text(LINKER_LDS, encoding="utf-8")
    defs = ["-DFOR_RTL"] if for_rtl else []
    subprocess.run(
        [GCC, "-march=rv64ima_zicsr", "-mabi=lp64", "-O2", "-mcmodel=medany",
         "-nostdlib", "-nostartfiles", "-ffreestanding", *defs,
         "-T", str(ld_file), str(s_file), str(c_file), "-o", str(elf)],
        check=True,
    )
    subprocess.run([OBJCOPY, "-O", "binary", str(elf), str(raw)], check=True)
    return elf, raw


def run_spike_golden(elf: Path, env: dict[str, str]) -> int:
    # Run Spike and dump memory word at 0x80022040 via --debug-cmd
    dbg = elf.parent / "spike.cmd"
    dbg.write_text("until pc 0 0x80003000\nrun 50000\nmem 0x80022040\nq\n", encoding="utf-8")
    # Simpler: run spike directly with -l? No, spike interactive debug runs tohost exit cleanly if we inspect mem right before tohost write!
    # Actually let's use spike --isa=rv64ima_zicsr -d --debug-cmd with breakpoint right after writing 0x80022040 (or extract symbol/commit log!).
    res = subprocess.run(
        [str(SPIKE), "--isa=rv64ima_zicsr", "-m0x80000000:0x40000", "--log-commits", str(elf)],
        env=env, capture_output=True, text=True, timeout=30,
    )
    if res.returncode != 0:
        raise RuntimeError(f"Spike failed rc={res.returncode}: {res.stderr[-400:]}")
    # Parse commit log for store to 0x80022040: `mem 0x0000000080022040 0x...`
    sig = None
    for line in (res.stderr + "\n" + res.stdout).splitlines():
        m = re.search(r"mem\s+0x0*80022040\s+0x([0-9a-fA-F]+)", line)
        if m:
            sig = int(m.group(1), 16)
    if sig is None:
        raise RuntimeError("Could not extract core_sig store to 0x80022040 from Spike commit log")
    return sig


def run_rtl_sim(bsv_src: Path, prog_bin: Path, td: Path, env: dict[str, str]) -> dict[str, int]:
    bdir = td / "bsc_out"
    bdir.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["bsc", "-u", "-verilog", "-vdir", str(bdir), "-bdir", str(bdir),
         "-p", f"{bsv_src.parent}:{XRABI}:+", str(bsv_src)],
        env=env, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE,
    )
    tb_cpp = td / "tb.cpp"
    tb_cpp.write_text(CPP_TB, encoding="utf-8")
    obj = td / "obj_dir"
    subprocess.run(
        ["verilator", "--cc", "--exe", "--build", "-j", "4", "-Wno-fatal",
         "--Mdir", str(obj), "-o", "sim", str(bdir / "mkRvCohTile64.v"), str(tb_cpp)],
        env=env, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE,
    )
    res = subprocess.run([str(obj / "sim"), str(prog_bin)], text=True, capture_output=True, timeout=30)
    if res.returncode != 0:
        raise RuntimeError(f"sim rc={res.returncode} stdout={res.stdout} stderr={res.stderr}")
    out = res.stdout
    vals: dict[str, int] = {}
    for k, v in re.findall(r"([A-Z0-9_]+)=(0x[0-9a-fA-F]+|\d+)", out):
        vals[k] = int(v, 0)
    return vals


def main() -> int:
    env = _env()
    with tempfile.TemporaryDirectory(prefix="rv64_coh_smode_") as d:
        td = Path(d)
        spike_elf, _ = build_elf_and_bin(td, for_rtl=False)
        _, rtl_bin = build_elf_and_bin(td, for_rtl=True)

        spike_sig = run_spike_golden(spike_elf, env)
        rtl = run_rtl_sim(BSV, rtl_bin, td / "run_good", env)

        exp_rocc = (0xCAFEBABE00001111 ^ 0x0000000012345678) + 0x5A5A
        assert rtl.get("HALTED") == 1, f"Tile did not halt: {rtl}"
        assert rtl["SIG"] == spike_sig, f"Spike mismatch: RTL=0x{rtl['SIG']:016x} vs Spike=0x{spike_sig:016x}"
        assert rtl["DBG_A0"] == spike_sig, f"Debug GPR mismatch: 0x{rtl['DBG_A0']:016x} != 0x{spike_sig:016x}"
        assert rtl["PF_CNT"] == 1 and rtl["PF_CAUSE"] == 15 and rtl["PF_VA"] == 0x40001000, f"Sv39 RO PF fail: {rtl}"
        assert rtl["IRQ_CNT"] == 1 and rtl["IRQ_CAUSE"] == 0x8000000000000005, f"S-timer IRQ fail: {rtl}"
        assert rtl["ROCC_OUT"] == exp_rocc and rtl["ROCC"] == 1, f"RoCC custom-0 fail: {rtl}"
        assert rtl["PTW_ACQ"] >= 3, f"Expected >=3 Sv39 PTW walks via CohManager: {rtl}"
        assert rtl["EVICTS"] >= 1, f"Expected >=1 dirty L1D eviction via CohRelease: {rtl}"

        # Real mutation test: disable Sv39 write-permission check in a temp copy -> RO store stops faulting -> KILLED!
        mut_dir = td / "run_mut"
        mut_dir.mkdir()
        mut_bsv = mut_dir / "RvCohTile.bsv"
        src = BSV.read_text(encoding="utf-8")
        needle = "Bool kindOk = isFetch ? x : (isWrite ? w : (r || (mxr && x)));"
        assert needle in src, "Mutation anchor missing"
        mut_bsv.write_text(src.replace(needle, "Bool kindOk = isFetch ? x : (isWrite ? True : (r || (mxr && x)));"), encoding="utf-8")
        mut_rtl = run_rtl_sim(mut_bsv, rtl_bin, mut_dir, env)
        if mut_rtl["SIG"] == spike_sig and mut_rtl["PF_CNT"] == 1:
            raise AssertionError("MUTATION SURVIVED: disabling Sv39 W-bit permission check was not caught!")

        print(
            f"RV64_COH_SMODE_BOOT_PASS "
            f"(sig=0x{spike_sig:016x}==Spike, commits={rtl['COMMITS']}, "
            f"ptw_walks={rtl['PTW_ACQ']}, dcache_evicts={rtl['EVICTS']}, "
            f"pf=scause15@0x40001000, irq=1, rocc=0x{rtl['ROCC_OUT']:016x}, "
            f"dbg_a0=OK, mut_pf_cnt={mut_rtl['PF_CNT']} KILLED)"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
