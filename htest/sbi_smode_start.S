.section .text.init
.globl _start
_start:
  la sp, _stack_top
  call m_main
1:
  j 1b

.globl m_trap_entry
.align 4
m_trap_entry:
  addi sp, sp, -64
  sw ra,  0(sp)
  sw t0,  4(sp)
  sw t1,  8(sp)
  sw t2, 12(sp)
  sw t3, 16(sp)
  sw t4, 20(sp)
  sw t5, 24(sp)
  sw t6, 28(sp)
  sw a0, 32(sp)
  sw a1, 36(sp)
  sw a2, 40(sp)
  sw a3, 44(sp)
  sw a4, 48(sp)
  sw a5, 52(sp)
  sw a6, 56(sp)
  sw a7, 60(sp)
  mv a0, sp
  call m_trap_handler
  lw ra,  0(sp)
  lw t0,  4(sp)
  lw t1,  8(sp)
  lw t2, 12(sp)
  lw t3, 16(sp)
  lw t4, 20(sp)
  lw t5, 24(sp)
  lw t6, 28(sp)
  lw a0, 32(sp)
  lw a1, 36(sp)
  lw a2, 40(sp)
  lw a3, 44(sp)
  lw a4, 48(sp)
  lw a5, 52(sp)
  lw a6, 56(sp)
  lw a7, 60(sp)
  addi sp, sp, 64
  mret

.globl s_trap_entry
.align 4
s_trap_entry:
  addi sp, sp, -16
  sw t0, 0(sp)
  csrr t0, sepc
  addi t0, t0, 4
  csrw sepc, t0
  lw t0, 0(sp)
  addi sp, sp, 16
  sret
