#!/bin/bash
# Brendan Lynskey 2025
# Build the whole SoC against the sibling repos (see filelist_full.txt) and run the
# system-level testbenches plus the audit tests.  Needs the sibling clones next to
# this repo: RISCV_RV32IMC_5stage, MMU, AXI4_Crossbar, RISCV_DMA, RISCV_IOMMU.
# Usage: scripts/run_system_tests.sh [tb_name ...]    (default: all)
cd "$(dirname "$0")/.."
CORE=../RISCV_RV32IMC_5stage/rtl
TBS=${@:-"tb_riscv_soc_top tb_cpu_integration tb_mmu_integration tb_dma_iommu_integration tb_periph_integration tb_fullsystem"}
PASS=0; FAIL=0
OUT=${TMPDIR:-/tmp}/soc_sys_$$
mkdir -p "$OUT"
for tb in $TBS; do
    sed "s#^tb/sv/tb_fullsystem.sv#tb/sv/$tb.sv#; s#^tb/audit/.*#tb/sv/$tb.sv#" filelist_full.txt > "$OUT/fl_$tb.txt"
    echo "===== $tb ====="
    if ! iverilog -g2012 -I $CORE/pkg -I $CORE/core -c "$OUT/fl_$tb.txt" -o "$OUT/$tb.vvp" 2>&1 | grep -v "warning"; then :; fi
    [ -f "$OUT/$tb.vvp" ] || { echo "[FAIL] $tb: compilation failed"; FAIL=$((FAIL+1)); continue; }
    LOG=$(echo finish | timeout 600 vvp "$OUT/$tb.vvp" 2>&1)
    echo "$LOG" | grep -E "\[PASS\]|\[FAIL\]|AXI-CHK|TIMEOUT"
    p=$(echo "$LOG" | grep -c "\[PASS\]"); f=$(echo "$LOG" | grep -c "\[FAIL\]\|AXI-CHK\] .*\(VALID\|payload\|LAST\)")
    echo "$tb: $p passed, $f failed"
    PASS=$((PASS+p)); FAIL=$((FAIL+f))
done
echo "===== audit tests ====="
A=$(bash tb/audit/run_audit.sh </dev/null 2>&1)
echo "$A" | grep -E "\[PASS\]|\[FAIL\]|fails="
p=$(echo "$A" | grep -c "\[PASS\]"); f=$(echo "$A" | grep -c "\[FAIL\]")
PASS=$((PASS+p)); FAIL=$((FAIL+f))
rm -rf "$OUT"
echo "SYSTEM TOTAL: $PASS passed, $FAIL failed"
[ $FAIL -eq 0 ]
