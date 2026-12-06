# Project 9: Real RISC-V Programs

Assembly -> assembler -> machine code -> instruction memory -> `Rv32iCpu` -> execution.

| Path | Purpose |
|---|---|
| `tools/rvasm.py` | RV32I assembler for the CPU's instruction set: labels, ABI register names, pseudo-instructions (`li mv j jr ret call nop neg not beqz bnez bgt ble ...`). `--selftest` checks the encodings against known instruction words |
| `tools/rvsim.py` | Reference RV32I simulator (instruction level) used to cross-check the RTL |
| `programs/*.s` | `fib` (Fibonacci), `sum_array` (sum and max), `mul` (shift-and-add multiply with `jal`/`ret`), `bubble_sort` |
| `programs/*.hex` | Assembled programs (`*.lst` are listings) |
| `tb/programs_tb.v` | Runs all four programs on four CPUs and checks every register, data-memory word and the final PC |

Assemble a program (Python 3):
```text
python Project9/tools/rvasm.py Project9/programs/fib.s -o Project9/programs/fib.hex -l Project9/programs/fib.lst
python Project9/tools/rvsim.py Project9/programs/fib.hex
```

Run all programs on the CPU (from the repo root, needs Icarus Verilog):
```text
.\run_test.bat Project9 programs
```

Expected results: `fib` a0 = 55 and F(0..10) at 0x200; `sum_array` a0 = 29, a1 = 9; `mul` s2 = 143, s3 = 699678; `bubble_sort` -3 -2 0 1 5 7 8 9 at 0x400.
