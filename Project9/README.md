# Project 9: Real RISC-V Programs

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
| `tools/` | My small assembler and an instruction-level reference simulator used to cross-check the Verilog CPU |
| `tb/programs_tb.v` | Runs all four programs on the CPU and checks the results |

The assembler handles the CPU's instruction set, ABI register names (`t0`, `a0`, `s2`, ...), labels, comments and the usual pseudo-instructions (`li`, `mv`, `j`, `ret`, `call`, `nop`, `beqz`, ...).

## The programs

| Program | What it does | Expected result | Instructions executed |
|---|---|---|---|
| `fib.s` | Fibonacci: stores F(0) to F(10) at `0x200` | `a0 = 55` | 84 |
| `sum_array.s` | Sum and maximum of `{3, -1, 4, 1, 5, 9, 2, 6}` stored at `0x300` | `a0 = 29`, `a1 = 9` | 81 |
| `mul.s` | Shift-and-add multiply subroutine (no M extension) using `jal` and `ret` | `s2 = 13 x 11 = 143`, `s3 = 1234 x 567 = 699678` | 110 |
| `bubble_sort.s` | Signed bubble sort of `{5, -2, 9, 1, 7, -3, 8, 0}` at `0x400` | `-3 -2 0 1 5 7 8 9` at `0x400` | 252 |

Every program ends in a `done: j done` loop, which is how the testbench knows it has finished.

## Testing

`tb/programs_tb.v` loads the four `.hex` files into four CPU instances. After each one reaches its halt loop, the testbench checks every register, the data-memory words and the final PC against the expected values.

Result: `fib`, `sum_array`, `mul` and `bubble_sort` all pass, `Programs Test: 0 mismatch(es)`.

## Running

From the repository root in PowerShell (needs Icarus Verilog):

```powershell
.\run_test.bat Project9 programs
```

A good run prints a `PASS` line for each program and ends with `ALL TESTS PASSED`. You will also see `Not enough words in the file for the requested range [0:1023]` warnings. They are harmless: each program is shorter than the 1024-word instruction memory, and the rest is filled with NOPs.

## Adding a program

Write `programs/myprog.s` ending in `done: j done`, assemble it into `programs/myprog.hex` with the assembler in `tools/`, then add a CPU instance and the expected values for it in `tb/programs_tb.v`.
