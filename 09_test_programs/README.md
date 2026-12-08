# 09_test_programs: Real RISC-V Programs

## What happens here

Testing single instructions does not show that they work together. This part runs whole programs (loops, a subroutine, sorting, string handling) on the single-cycle CPU and checks the final registers and memory. It adds no hardware.

## Details

This folder holds the program tests: real RISC-V programs that run on the CPU from 08_cpu_single_cycle. It does not contain an assembler.

The programs are embedded in `tb/programs_tb.v` as machine code, one 32-bit word per instruction, written into each CPU's instruction memory. Every line carries the assembly instruction as a comment.

```text
programs_tb.v (machine code + assembly comments) -> InstrMem -> Rv32iCpu -> execution -> checked
```

## Contents

| Path | What it is |
|---|---|
| `tb/programs_tb.v` | Embeds the five programs, runs them on five CPU instances in parallel and checks the results |

## The programs

| Program | What it does | Expected result | Instructions executed |
|---|---|---|---|
| `fib` | Fibonacci: stores F(0) to F(10) at `0x200` | `a0 = 55` | 84 |
| `sum_array` | Sum and maximum of `{3, -1, 4, 1, 5, 9, 2, 6}` stored at `0x300` | `a0 = 29`, `a1 = 9` | 81 |
| `mul` | Shift-and-add multiply subroutine (no M extension) using `jal` and `ret` | `s2 = 13 x 11 = 143`, `s3 = 1234 x 567 = 699678` | 110 |
| `bubble_sort` | Signed bubble sort of `{5, -2, 9, 1, 7, -3, 8, 0}` at `0x400` | `-3 -2 0 1 5 7 8 9` at `0x400` | 252 |
| `byte_ops` | LB LBU LH LHU SB SH: sign and zero extension on every lane (`0x600`), sub-word stores into a word with the neighbouring words checked (`0x604`), then string work on `"Hello, RV32I!"` at `0x700`: `strlen` with LBU (13), upper-case with SB, reverse in place, sum of the bytes | string becomes `!I23VR ,OLLEH` (first word `0x33324921`), `t1 = 13`, `s11 = 0x337` | 381 |

Every program ends in a `done: j done` loop, which is how the testbench knows it has finished.

## Testing

`tb/programs_tb.v` writes the five programs into five CPU instances. After each one reaches its halt loop, the testbench checks every register, the data-memory words and the final PC against the expected values.

Result: `fib`, `sum_array`, `mul`, `bubble_sort` and `byte_ops` all pass, `Programs Test: 0 mismatch(es)`.

The expected values were computed with an external RISC-V reference (an emulator running the same machine code) and typed into the testbench. They are not produced by the RTL. The reference and the scripts that were used to compute them are not part of this repository.

## Running

From the repository root in PowerShell (needs Icarus Verilog):

```powershell
.\run_test.bat 09_test_programs programs
```

A good run prints a `PASS` line for each program and ends with `ALL TESTS PASSED`.
