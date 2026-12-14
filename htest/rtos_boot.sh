#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-/tmp/rvcore_rtos}"
rm -rf "$OUT" && mkdir -p "$OUT/hwsrc" "$OUT/rtl" "$OUT/.bsc"

FK="${FREERTOS_KERNEL:-/tmp/os-cache/FreeRTOS-Kernel}"
if [ ! -d "$FK/portable/GCC/RISC-V" ]; then
  mkdir -p "$(dirname "$FK")"
  git clone --depth=1 https://github.com/FreeRTOS/FreeRTOS-Kernel.git "$FK"
fi

# Generate RvcoreRegs.bsv & compile mkRvcoreRtosTop.v
WS="${OUT}/ws"
mkdir -p "$WS"
if [ -z "${XR_REPOS:-}" ]; then
  for cand in "$(cd "$ROOT/.." && pwd)" /tmp/ws "${GITHUB_WORKSPACE:-}/.." "$HOME/xr/repos"; do
    if [ -d "$cand/xrabi" ]; then XR_REPOS="$cand"; break; fi
  done
fi
XR_REPOS="${XR_REPOS:-$(cd "$ROOT/.." && pwd)}"
for p in xrabi xrmath xrchan xrtrust; do
  [ -d "$XR_REPOS/$p" ] && ln -s "$XR_REPOS/$p" "$WS/$p"
done
ln -s "$ROOT" "$WS/rvcore"

if [ -x /home/heke/xr/xirang/.venv/bin/python ]; then
  /home/heke/xr/xirang/.venv/bin/python -m xirang.cli -p "$WS" gen rvcore -o "$OUT" >/dev/null
elif command -v xirang >/dev/null 2>&1; then
  xirang -p "$WS" gen rvcore -o "$OUT" >/dev/null
else
  "${XR_PY:-python3}" -m xirang.cli -p "$WS" gen rvcore -o "$OUT" >/dev/null
fi
cp "$ROOT/htest/RvcoreRtosTop.bsv" "$OUT/hwsrc/RvcoreRtosTop.bsv"

BSC_P="$OUT/hwsrc:$ROOT/hwsrc:$XR_REPOS/xrabi/hwsrc:$XR_REPOS/xrmath/hwsrc:$XR_REPOS/xrchan/hwsrc:$XR_REPOS/xrtrust/hwsrc:+"
bsc +RTS -K512m -RTS -verilog -u -vdir "$OUT/rtl" -bdir "$OUT/.bsc" -info-dir "$OUT/.bsc"   -p "$BSC_P" -g mkRvcoreRtosTop "$OUT/hwsrc/RvcoreRtosTop.bsv" >/dev/null 2>&1

riscv64-unknown-elf-gcc -march=rv32im_zicsr -mabi=ilp32 -Os -ffreestanding -nostdlib \
  -DportasmHANDLE_INTERRUPT=0 -I"$ROOT/htest" -I"$FK/include" \
  -I"$FK/portable/GCC/RISC-V" \
  -I"$ROOT/htest/include" \
  -I"$FK/portable/GCC/RISC-V/chip_specific_extensions/RV32I_CLINT_no_extensions" \
  -T "$ROOT/htest/rtos.ld" \
  "$ROOT/htest/rtos_start.S" "$ROOT/htest/rtos_app.c" \
  "$FK/tasks.c" "$FK/queue.c" "$FK/list.c" \
  "$FK/portable/MemMang/heap_4.c" \
  "$FK/portable/GCC/RISC-V/port.c" \
  "$FK/portable/GCC/RISC-V/portASM.S" \
  -lgcc -o "$OUT/rtos.elf"

riscv64-unknown-elf-objcopy -O binary "$OUT/rtos.elf" "$OUT/rtos.bin"
python3 - "$OUT/rtos.bin" "$OUT/rtos.hex" <<'PY'
import sys
b = open(sys.argv[1], "rb").read()
b += b"\x00" * ((-len(b)) % 4)
with open(sys.argv[2], "w") as out:
    for i in range(0, len(b), 4):
        out.write(f"{int.from_bytes(b[i:i+4], 'little'):08x}\n")
PY

VERILATOR_BIN=/usr/bin/verilator
[ -x "$VERILATOR_BIN" ] || VERILATOR_BIN=verilator
"$VERILATOR_BIN" --binary -Wno-fatal -Mdir "$OUT/obj" --top-module tb_rtos \
  "$OUT/rtl/mkRvcoreRtosTop.v" "$ROOT/htest/tb_rtos.sv" -o sim >/dev/null

"$OUT/obj/sim" +hex="$OUT/rtos.hex" | tee "$OUT/rtos.log"
grep -q "FREERTOS_RVCORE_RTL_PASS sum=10" "$OUT/rtos.log"
