# Project 9: Real RISC-V Programs

The full software flow: write assembly, assemble it to machine code, load it into instruction memory, and run it on the CPU.

```text
RISC-V assembly (.s) -> rvasm.py -> machine code (.hex) -> InstrMem -> Rv32iCpu -> execution
```

| | |
|---|---|
| **Roadmap part** | Part 12 (run real RISC-V programs) |
| **Depends on** | Project 8 (CPU), Python 3 for the tools |
| **Used by** | Later: memory map and I/O, FPGA demo programs |
| **Test module** | `programs` |

## Contents

| Path | Purpose |
|---|---|
| `tools/rvasm.py` | RV32I assembler for this CPU's instruction set |
| `tools/rvsim.py` | Reference RV32I simulator (instruction level), used to cross-check the RTL |
| `programs/*.s` | Assembly sources |
| `programs/*.hex` | Assembled programs (one 32-bit hex word per line, loaded with `$readmemh`) |
| `programs/*.lst` | Assembly listings (address, machine code, source) |
| `tb/programs_tb.v` | Runs all four programs on four CPU instances and checks the results |

## Assembler (`tools/rvasm.py`)

```text
python rvasm.py prog.s -o prog.hex [-l prog.lst]
python rvasm.py --selftest
```

- Supports the CPU's instruction set: R/I ALU, LW, SW, branches, JAL, JALR, LUI, AUIPC.
- ABI register names (`zero ra sp gp tp t0-t6 s0-s11 a0-a7`, `fp`), labels, and `#` comments.
- Pseudo-instructions: `nop mv li j jr ret call neg not beqz bnez bltz bgez bgt ble bgtu bleu`.
- `--selftest` checks the encodings against known instruction words.

## Reference simulator (`tools/rvsim.py`)

```text
python rvsim.py prog.hex [max_steps]
```

Runs the program until it reaches a jump-to-self halt loop (`done: j done`), then prints the registers and the non-zero data memory words. It is an independent implementation of the instruction set, so a program that gives the same result in `rvsim.py` and on the Verilog CPU is strong evidence that both are right.

## Programs

| Program | What it does | Expected result | Instructions executed |
|---|---|---|---|
| `fib.s` | Fibonacci: stores F(0)..F(10) at `0x200` | `a0 = 55` (F(10)) | 84 |
| `sum_array.s` | Sum and maximum of `{3, -1, 4, 1, 5, 9, 2, 6}` stored at `0x300` | `a0 = 29`, `a1 = 9` | 81 |
| `mul.s` | Shift-and-add multiply subroutine (no M extension) using `jal` / `ret` / `call` | `s2 = 13 x 11 = 143`, `s3 = 1234 x 567 = 699678` | 110 |
| `bubble_sort.s` | Signed bubble sort of `{5, -2, 9, 1, 7, -3, 8, 0}` at `0x400` | `-3 -2 0 1 5 7 8 9` at `0x400` | 252 |

Every program ends in a `done: j done` halt loop. The instruction counts are from `rvsim.py`.

## Verification

`tb/programs_tb.v` loads the four `.hex` files into four CPU instances and, after each halts, checks every register, the data-memory words, and the final PC against the expected values.

**Result:** `fib`, `sum_array`, `mul`, `bubble_sort` all PASS, `Programs Test: 0 mismatch(es)`.

## Running

Assemble and run one program in the reference simulator (from the repository root; use `python3` on Linux/macOS):

```powershell
python Project9/tools/rvasm.py Project9/programs/fib.s -o Project9/programs/fib.hex -l Project9/programs/fib.lst
python Project9/tools/rvsim.py Project9/programs/fib.hex
```

Run all four programs on the Verilog CPU (needs Icarus Verilog on PATH):

```powershell
.\run_test.bat Project9 programs
```

A passing run prints one `PASS` line per program and ends with `ALL TESTS PASSED`. The harmless `$readmemh ... Not enough words [0:1023]` warnings are expected: each program is shorter than the 1024-word instruction memory.

## Adding your own program

1. Write `programs/myprog.s` and end it with `done: j done`.
2. Assemble it: `python Project9/tools/rvasm.py Project9/programs/myprog.s -o Project9/programs/myprog.hex -l Project9/programs/myprog.lst`.
3. Check it with `rvsim.py`, then add a CPU instance and expected values for it in `tb/programs_tb.v`.
