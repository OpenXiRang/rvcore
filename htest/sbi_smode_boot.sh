#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-/tmp/rvcore_sbi_smode}"
rm -rf "$OUT" && mkdir -p "$OUT/hwsrc" "$OUT/rtl" "$OUT/.bsc"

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
cp "$ROOT/htest/RvcoreSmodeTop.bsv" "$OUT/hwsrc/RvcoreSmodeTop.bsv"

BSC_P="$OUT/hwsrc:$ROOT/hwsrc:$XR_REPOS/xrabi/hwsrc:$XR_REPOS/xrmath/hwsrc:$XR_REPOS/xrchan/hwsrc:$XR_REPOS/xrtrust/hwsrc:+"
bsc +RTS -K512m -RTS -verilog -u -vdir "$OUT/rtl" -bdir "$OUT/.bsc" -info-dir "$OUT/.bsc"   -p "$BSC_P" -g mkRvcoreSmodeTop "$OUT/hwsrc/RvcoreSmodeTop.bsv" >/dev/null 2>&1

riscv64-unknown-elf-gcc -march=rv32ima_zicsr -mabi=ilp32 -Os -ffreestanding -nostdlib   -T "$ROOT/htest/sbi_smode.ld"   "$ROOT/htest/sbi_smode_start.S" "$ROOT/htest/sbi_smode_app.c"   -lgcc -o "$OUT/sbi_smode.elf"

riscv64-unknown-elf-objcopy -O binary "$OUT/sbi_smode.elf" "$OUT/sbi_smode.bin"
python3 - "$OUT/sbi_smode.bin" "$OUT/sbi_smode.hex" <<'PY'
import sys
b = open(sys.argv[1], "rb").read()
b += b"\x00" * ((-len(b)) % 4)
with open(sys.argv[2], "w") as out:
    for i in range(0, len(b), 4):
        out.write(f"{int.from_bytes(b[i:i+4], 'little'):08x}\n")
PY

VERILATOR_BIN=/usr/bin/verilator
[ -x "$VERILATOR_BIN" ] || VERILATOR_BIN=verilator
"$VERILATOR_BIN" --binary -Wno-fatal -Mdir "$OUT/obj" --top-module tb_sbi_smode   "$OUT/rtl/mkRvcoreSmodeTop.v" "$ROOT/htest/tb_sbi_smode.sv" -o sim >/dev/null

"$OUT/obj/sim" +hex="$OUT/sbi_smode.hex" | tee "$OUT/sim.log"
grep -q "SBI_SMODE_RVCORE_RTL_PASS" "$OUT/sim.log"
