# 09_assembler_programs: Real RISC-V Programs

With the CPU working, this project runs actual programs on it: write assembly, turn it into machine code, load it into the instruction memory and let the CPU execute it.

```text
RISC-V assembly (.s) -> machine code (.hex) -> InstrMem -> Rv32iCpu -> execution
```

## Contents

| Path | What it is |
|---|---|
| `programs/*.s` | The assembly programs |
| `programs/*.hex` | The assembled machine code, one 32-bit word per line (loaded with `$readmemh`) |
| `programs/*.lst` | Listings with address, machine code and source |
| `tools/` | My small assembler (`rvasm.py`), an instruction-level reference simulator (`rvsim.py`) and `oracle_check.py`, which checks a program against GNU `as` and the Unicorn RISC-V emulator |
| `tb/programs_tb.v` | Runs all five programs on the CPU and checks the results |

The assembler handles the CPU's instruction set, ABI register names (`t0`, `a0`, `s2`, ...), labels, comments and the usual pseudo-instructions (`li`, `mv`, `j`, `ret`, `call`, `nop`, `beqz`, ...).

## The programs

| Program | What it does | Expected result | Instructions executed |
|---|---|---|---|
| `fib.s` | Fibonacci: stores F(0) to F(10) at `0x200` | `a0 = 55` | 84 |
| `sum_array.s` | Sum and maximum of `{3, -1, 4, 1, 5, 9, 2, 6}` stored at `0x300` | `a0 = 29`, `a1 = 9` | 81 |
| `mul.s` | Shift-and-add multiply subroutine (no M extension) using `jal` and `ret` | `s2 = 13 x 11 = 143`, `s3 = 1234 x 567 = 699678` | 110 |
| `bubble_sort.s` | Signed bubble sort of `{5, -2, 9, 1, 7, -3, 8, 0}` at `0x400` | `-3 -2 0 1 5 7 8 9` at `0x400` | 252 |
| `byte_ops.s` | LB LBU LH LHU SB SH: sign and zero extension on every lane (`0x600`), sub-word stores into a word with the neighbouring words checked (`0x604`), then string work on `"Hello, RV32I!"` at `0x700`: `strlen` with LBU (13), upper-case with SB, reverse in place, sum of the bytes | string becomes `!I23VR ,OLLEH` (first word `0x33324921`), `t1 = 13`, `s11 = 0x337` | 381 |

Every program ends in a `done: j done` loop, which is how the testbench knows it has finished.

## Testing

`tb/programs_tb.v` loads the five `.hex` files into five CPU instances. After each one reaches its halt loop, the testbench checks every register, the data-memory words and the final PC against the expected values.

Result: `fib`, `sum_array`, `mul`, `bubble_sort` and `byte_ops` all pass, `Programs Test: 0 mismatch(es)`.

The expected values do not come from my own simulator. They come from the Unicorn RISC-V emulator running the program assembled by GNU `as`, which shares no code with `rvsim.py` or the Verilog. `tools/oracle_check.py` does this check for a program (Linux or WSL; it needs `binutils-riscv64-unknown-elf` and `pip install unicorn`):

```bash
python 09_assembler_programs/tools/oracle_check.py 09_assembler_programs/programs/byte_ops.s
```

It assembles the program with GNU `as`, links it at address 0 (so the `call` pseudo-instruction becomes a single `jal`, like in `rvasm.py`), checks that the machine code is identical to what `rvasm.py` produces, runs it in Unicorn, and compares all registers and data memory with `rvsim.py`. All five programs pass this check. Unicorn has a single address space, so programs must keep their code below their data.

## Running

From the repository root in PowerShell (needs Icarus Verilog):

```powershell
.\run_test.bat 09_assembler_programs programs
```

A good run prints a `PASS` line for each program and ends with `ALL TESTS PASSED`. You will also see `Not enough words in the file for the requested range [0:1023]` warnings. They are harmless: each program is shorter than the 1024-word instruction memory, and the rest is filled with NOPs.

## Adding a program

Write `programs/myprog.s` ending in `done: j done`, assemble it into `programs/myprog.hex` with the assembler in `tools/`, run `tools/oracle_check.py` on it to get independent expected values, then add a CPU instance and those expected values in `tb/programs_tb.v`. If the new program runs longer than the cycle count in the testbench, raise it.
