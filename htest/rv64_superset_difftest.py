#!/usr/bin/env python3
"""Differential verification of SpinalHDL RvIsaPipeline RTL against Spike."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RTL = ROOT / "rtl" / "RvIsaPipeline.sv"
SPIKE = Path(shutil.which("spike") or str(Path.home() / "tools/spike/bin/spike"))
GCC = "riscv64-unknown-elf-gcc"
OBJCOPY = "riscv64-unknown-elf-objcopy"

ASM_SRC = r"""
.section .text.init
.globl _start
_start:
    # Base RV64I arithmetic, shifts, logical, comparisons
    addi x1, x0, 17
    addi x2, x0, -5
    add  x3, x1, x2
    sub  x4, x1, x2
    sll  x5, x1, x1
    srl  x6, x4, x1
    sra  x7, x2, x1
    xor  x8, x1, x2
    or   x9, x1, x2
    and  x10, x1, x2
    slt  x11, x2, x1
    sltu x12, x2, x1
    lui  x13, 0x12345
    auipc x14, 0x2

    # RV64M multiply / divide / rem
    mul   x15, x1, x2
    div   x16, x1, x2
    divu  x17, x1, x1
    rem   x18, x1, x2
    remu  x19, x1, x2
    div   x20, x1, x0
    divu  x21, x1, x0
    rem   x22, x1, x0
    remu  x23, x1, x0

    # RV64 Zba (sh1add) & Zicond (czero.eqz / czero.nez)
    sh1add x24, x1, x4
    czero.eqz x25, x1, x0
    czero.eqz x26, x1, x2
    czero.nez x27, x1, x0
    czero.nez x28, x1, x2

    # OP-32 (addw/subw/mulw)
    addw x29, x1, x2
    subw x30, x2, x1
    mulw x31, x1, x2

    # Memory store / load round-trip (base = 0x80001000)
    addi x5, x0, 1
    slli x5, x5, 31
    lui  x6, 1
    add  x5, x5, x6
    sd   x15, 0(x5)
    ld   x6, 0(x5)
    sw   x3, 8(x5)
    lw   x7, 8(x5)
    lwu  x8, 8(x5)
    sb   x2, 16(x5)
    lb   x9, 16(x5)
    lbu  x10, 16(x5)

    # Atomic AMOADD.D
    addi x11, x0, 100
    sd   x11, 24(x5)
    addi x12, x0, 23
    amoadd.d x13, x12, (x5)
    ld   x14, 0(x5)

    # Branch & JAL/JALR
    addi x16, x0, 0
    beq  x1, x1, br_ok
    addi x16, x0, 999
br_ok:
    jal  x17, fn_add
    j    done
fn_add:
    addi x16, x16, 42
    jalr x0, x17, 0
done:
    ebreak
    j done
"""

LINKER_LDS = r"""
OUTPUT_ARCH(riscv)
ENTRY(_start)
SECTIONS {
  . = 0x80000000;
  .text : { *(.text.init) *(.text*) }
  . = 0x80001000;
  .data : { *(.data*) }
}
"""

CPP_TB = r"""
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <vector>
#include "VRvIsaPipeline.h"
#include "verilated.h"

static constexpr uint64_t BASE = 0x80000000ULL;
static constexpr size_t MEM_SZ = 0x20000;

int main(int argc, char** argv) {
    if (argc < 2) return 2;
    Verilated::commandArgs(argc, argv);
    std::vector<uint8_t> mem(MEM_SZ, 0);
    std::ifstream bin(argv[1], std::ios::binary);
    if (!bin) return 3;
    bin.read(reinterpret_cast<char*>(mem.data()), MEM_SZ);

    auto read64 = [&](uint64_t a) -> uint64_t {
        if (a < BASE || a - BASE + 8 > MEM_SZ) return 0;
        uint64_t v = 0;
        std::memcpy(&v, mem.data() + (a - BASE), 8);
        return v;
    };
    auto read32 = [&](uint64_t a) -> uint32_t {
        if (a < BASE || a - BASE + 4 > MEM_SZ) return 0;
        uint32_t v = 0;
        std::memcpy(&v, mem.data() + (a - BASE), 4);
        return v;
    };
    auto write_strb = [&](uint64_t a, uint64_t d, uint8_t strb) {
        if (a < BASE || a - BASE + 8 > MEM_SZ) return;
        for (int i = 0; i < 8; i++) {
            if ((strb >> i) & 1) mem[a - BASE + i] = static_cast<uint8_t>((d >> (8 * i)) & 0xff);
        }
    };

    VRvIsaPipeline dut;
    dut.clk = 0;
    dut.resetn = 0;
    dut.io_resetVec = BASE;
    dut.io_runEn = 0;
    dut.io_imemRdata = 0;
    dut.io_dmemRdata = 0;
    for (int i = 0; i < 4; i++) {
        dut.clk = 0; dut.eval();
        dut.clk = 1; dut.eval();
    }
    dut.resetn = 1;
    dut.io_runEn = 1;

    for (int cyc = 0; cyc < 500; cyc++) {
        dut.clk = 0;
        dut.eval();
        dut.io_imemRdata = read32(dut.io_imemAddr);
        dut.eval();
        if (dut.io_dmemValid) {
            dut.io_dmemRdata = read64(dut.io_dmemAddr);
        } else {
            dut.io_dmemRdata = 0;
        }
        dut.eval();
        if (dut.io_rvfiValid) {
            std::printf("0x%016llx 0x%08x x%02u 0x%016llx\n",
                        static_cast<unsigned long long>(dut.io_rvfiPc),
                        static_cast<unsigned int>(dut.io_rvfiInsn),
                        static_cast<unsigned int>(dut.io_rvfiRd),
                        static_cast<unsigned long long>(dut.io_rvfiWdata));
        }
        if (dut.io_dmemValid && dut.io_dmemWrite) {
            write_strb(dut.io_dmemAddr, dut.io_dmemWdata, dut.io_dmemWstrb);
        }
        dut.clk = 1;
        dut.eval();
        if (dut.io_halted) break;
    }
    return 0;
}
"""

COMMIT_RE = re.compile(
    r"core\s+0:\s+\d+\s+(0x[0-9a-f]+)\s+\((0x[0-9a-f]+)\)(?:\s+x\s*(\d+)\s+(0x[0-9a-f]+))?"
)

def main() -> int:
    with tempfile.TemporaryDirectory() as td:
        t = Path(td)
        (t / "prog.S").write_text(ASM_SRC)
        (t / "link.ld").write_text(LINKER_LDS)
        (t / "tb.cpp").write_text(CPP_TB)
        subprocess.run([
            GCC, "-march=rv64ima_zba_zicond", "-mabi=lp64", "-nostdlib",
            "-T", str(t / "link.ld"), str(t / "prog.S"), "-o", str(t / "prog.elf"),
        ], check=True)
        subprocess.run([
            OBJCOPY, "-O", "binary", str(t / "prog.elf"), str(t / "prog.bin"),
        ], check=True)

        env = os.environ.copy()
        env["PATH"] = ":".join([str(Path.home() / p) for p in ("tools/oss-cad-suite/bin", "tools/verilator-5.050/bin") if (Path.home() / p).is_dir()] + [env['PATH']])
        subprocess.run([
            "verilator", "--cc", "--exe", "--build", "-j", "4", "-Wno-fatal",
            "--Mdir", str(t / "obj"), str(RTL), str(t / "tb.cpp"),
            "-o", "sim_rv",
        ], env=env, check=True, stdout=subprocess.DEVNULL)

        rtl_out = subprocess.check_output([str(t / "obj" / "sim_rv"), str(t / "prog.bin")], text=True)
        rtl_trace = []
        for line in rtl_out.strip().splitlines():
            pc_s, insn_s, rd_s, w_s = line.split()
            rtl_trace.append((int(pc_s, 16), int(insn_s, 16), int(rd_s[1:]), int(w_s, 16)))

        sp = subprocess.run([
            str(SPIKE), "--isa=rv64ima_zba_zicond", "-m0x80000000:0x20000",
            "--log-commits", f"--instructions={len(rtl_trace) + 12}", "--pc=0x80000000", "--disable-dtb", str(t / "prog.elf"),
        ], capture_output=True, text=True)
        sp_trace = []
        for line in (sp.stdout + "\n" + sp.stderr).splitlines():
            m = COMMIT_RE.search(line)
            if not m:
                continue
            pc = int(m.group(1), 16)
            insn = int(m.group(2), 16)
            if pc < 0x80000000:
                continue
            if insn == 0x00100073:
                break
            rd = int(m.group(3)) if m.group(3) else 0
            wd = int(m.group(4), 16) if m.group(4) else 0
            sp_trace.append((pc, insn, rd, wd))

        print(f"RTL commits: {len(rtl_trace)}, Spike commits: {len(sp_trace)}")
        if len(rtl_trace) != len(sp_trace):
            print("COUNT MISMATCH!")
            for i in range(max(len(rtl_trace), len(sp_trace))):
                r = rtl_trace[i] if i < len(rtl_trace) else None
                s = sp_trace[i] if i < len(sp_trace) else None
                mark = "OK" if r == s else "DIFF"
                print(f"  [{i:02d}] {mark} RTL={r} SPK={s}")
            return 1

        for i, (r, s) in enumerate(zip(rtl_trace, sp_trace)):
            if r != s:
                print(f"MISMATCH at commit {i}:")
                print(f"  RTL: pc=0x{r[0]:x} insn=0x{r[1]:08x} x{r[2]}={r[3]:#x}")
                print(f"  SPK: pc=0x{s[0]:x} insn=0x{s[1]:08x} x{s[2]}={s[3]:#x}")
                return 1
        print(f"RV64_SUPERSET_SPIKE_DIFFTEST_PASS ({len(rtl_trace)}/{len(sp_trace)} commits exact match)")
        return 0

if __name__ == "__main__":
    sys.exit(main())
