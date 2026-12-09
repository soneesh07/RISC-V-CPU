#!/usr/bin/env bash
# Compile and run every testbench. Usage: ./run_all.sh
set -u
cd "$(dirname "$0")"
R3=03_registers_memory/src
CPU="01_logic_gates/src/*.v 02_alu/src/*.v $R3/dff.v $R3/bit.v $R3/reg.v $R3/pc.v $R3/reg32.v $R3/regfile.v 04_decoder_immgen/src/*.v 05_control_unit/src/*.v 06_memory_system/src/*.v 07_branch_nextpc/src/*.v"
out=$(mktemp -d); pass=0; fail=0
for tb in [0-9]*/tb/*_tb.v; do
  case $tb in
    01_*) src="01_logic_gates/src/*.v" ;;
    02_*) src="01_logic_gates/src/*.v 02_alu/src/*.v" ;;
    03_*) src="01_logic_gates/src/*.v 02_alu/src/*.v $R3/*.v" ;;
    04_*) src="01_logic_gates/src/*.v 04_decoder_immgen/src/*.v" ;;
    05_*) src="01_logic_gates/src/*.v 04_decoder_immgen/src/*.v 05_control_unit/src/*.v" ;;
    06_*) src="06_memory_system/src/*.v" ;;
    07_*) src="07_branch_nextpc/src/*.v" ;;
    08_*|09_*) src="$CPU 08_cpu_single_cycle/src/*.v" ;;
    10_*) src="$CPU 08_cpu_single_cycle/src/*.v 10_computer_io/src/*.v" ;;
    11_*) src="$CPU 08_cpu_single_cycle/src/*.v 10_computer_io/src/addr_decoder.v 10_computer_io/src/io_regs.v 11_cpu_pipeline/src/*.v" ;;
  esac
  mkdir -p "${tb%%/*}/sim"
  top=$(sed -n 's/^[[:space:]]*module[[:space:]]\+\([A-Za-z0-9_]*\).*/\1/p' "$tb" | head -1)
  if iverilog -g2012 -s "$top" -o "$out/t.vvp" $src "$tb" >"$out/log" 2>&1 &&
     timeout 600 vvp -N "$out/t.vvp" >>"$out/log" 2>&1 &&
     ! grep -qE 'FAIL|ERROR|MISMATCH' "$out/log"; then
    pass=$((pass+1)); echo "PASS $tb"
  else
    fail=$((fail+1)); echo "FAIL $tb"; tail -5 "$out/log"
  fi
  rm -f "$out/t.vvp"
done
rm -rf "$out"
echo "passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
