# Project 2: Arithmetic and the ALU

Binary adders and two ALUs: the 16-bit Hack ALU from Nand2Tetris (foundation), and the **32-bit RV32I ALU (`Alu32`)** used by the CPU.

| | |
|---|---|
| **Roadmap part** | Part 3 (32-bit datapath) and Part 4 (RV32I ALU) |
| **Depends on** | Project 1 (gates, `And16`, `Or16`, `Xor`) |
| **Used by** | Project 3 (`PC` uses `Add32`), Project 8 (`Alu32` in the CPU) |

## Modules (`src/`)

| Module | File | Function |
|---|---|---|
| `Halfadder` | `halfadder.v` | 1-bit add: `sum = a ^ b`, `carry = a & b` |
| `Fulladder` | `fulladder.v` | 1-bit add with carry-in (two half adders + OR) |
| `Add16` | `add16.v` | 16-bit ripple-carry adder |
| `Inc16` | `inc16.v` | 16-bit incrementer (`in + 1`) |
| `Alu` | `alu.v` | Hack ALU: 16-bit, 6 control bits, 18 functions, `zr` / `ng` flags |
| `Add32c` | `add32c.v` | 32-bit ripple-carry adder with carry-in and carry-out (32 full adders) |
| `Add32` | `add32.v` | 32-bit adder, no carry-in (wrapper around `Add32c` with `cin = 0`) |
| **`Alu32`** | `alu32.v` | **RV32I ALU: 10 operations + zero flag** |

```text
Project 1 gates
   |-- Halfadder -- Fulladder -- Add16 -- Inc16 -- Alu (Hack, 16-bit)
   `-- Fulladder x32 -- Add32c -- Add32
                          `----- Alu32 (RV32I, 32-bit)
```

## Alu32 (the CPU's ALU)

```text
Alu32(a[31:0], b[31:0], alu_ctrl[3:0]) -> out[31:0], zero
```

| `alu_ctrl` | Operation | Result |
|---|---|---|
| `0000` | ADD | `a + b` |
| `0001` | SUB | `a - b` (computed as `a + ~b + 1` on the same adder) |
| `0010` | AND | `a & b` |
| `0011` | OR | `a \| b` |
| `0100` | XOR | `a ^ b` |
| `0101` | SLL | `a << b[4:0]` |
| `0110` | SRL | `a >> b[4:0]` (logical) |
| `0111` | SRA | `a >>> b[4:0]` (arithmetic, keeps the sign) |
| `1000` | SLT | `1` if `a < b` signed, else `0` |
| `1001` | SLTU | `1` if `a < b` unsigned, else `0` |
| other | | `0` |

- `zero = 1` when `out == 0`.
- Shift amount is only the low 5 bits of `b`.
- The same `alu_ctrl` encoding is produced by `AluControl` in Project 5.
- Branch use: BEQ/BNE run SUB and look at `zero`; BLT/BGE run SLT and BLTU/BGEU run SLTU and look at `out[0]`.
- ADD/SUB share one adder: when `alu_ctrl == 0001`, `b` is inverted (32 XOR gates) and the carry-in is set to 1.

## Hack ALU (`Alu`, 16-bit, foundation)

Inputs `a`, `b` (16-bit) and control bits `zx nx zy ny f no`. Processing order:

```text
a -> zero(zx) -> negate(nx) --+
                              +--> AND / ADD (f) -> negate(no) -> out
b -> zero(zy) -> negate(ny) --+
```

| Function | zx | nx | zy | ny | f | no |
|---|--:|--:|--:|--:|--:|--:|
| `0` | 1 | 0 | 1 | 0 | 1 | 0 |
| `1` | 1 | 1 | 1 | 1 | 1 | 1 |
| `-1` | 1 | 1 | 1 | 0 | 1 | 0 |
| `a` | 0 | 0 | 1 | 1 | 0 | 0 |
| `b` | 1 | 1 | 0 | 0 | 0 | 0 |
| `!a` | 0 | 0 | 1 | 1 | 0 | 1 |
| `!b` | 1 | 1 | 0 | 0 | 0 | 1 |
| `-a` | 0 | 0 | 1 | 1 | 1 | 1 |
| `-b` | 1 | 1 | 0 | 0 | 1 | 1 |
| `a+1` | 0 | 1 | 1 | 1 | 1 | 1 |
| `b+1` | 1 | 1 | 0 | 1 | 1 | 1 |
| `a-1` | 0 | 0 | 1 | 1 | 1 | 0 |
| `b-1` | 1 | 1 | 0 | 0 | 1 | 0 |
| `a+b` | 0 | 0 | 0 | 0 | 1 | 0 |
| `a-b` | 0 | 1 | 0 | 0 | 1 | 1 |
| `b-a` | 0 | 0 | 0 | 1 | 1 | 1 |
| `a&b` | 0 | 0 | 0 | 0 | 0 | 0 |
| `a\|b` | 0 | 1 | 0 | 1 | 0 | 1 |

Flags: `zr = 1` when `out == 0`; `ng = out[15]` (negative in two's complement).

## Verification (`tb/`)

All testbenches are self-checking (`PASS` / `FAIL` per case).

| Testbench | Covers |
|---|---|
| `halfadder_tb.v` | All 4 input combinations |
| `fulladder_tb.v` | All 8 input combinations |
| `add16_tb.v` | Arithmetic and carry cases |
| `inc16_tb.v` | Normal, boundary, and wraparound |
| `alu_tb.v` | All 18 Hack ALU functions, checking `out`, `zr`, `ng` |
| `add32_tb.v` | 12 groups: zero, basic, max + 0, carry from bit 15 into 16, carry through the upper half and all 32 bits, max + max, alternating patterns, mixed values |
| `alu32_tb.v` | Every operation (ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU) with edge cases such as `-2^31 < 0`, signed vs unsigned comparison, and the zero flag |

## Running the tests

From the repository root (PowerShell):

```powershell
.\run_test.bat Project2 halfadder
.\run_test.bat Project2 fulladder
.\run_test.bat Project2 add16
.\run_test.bat Project2 inc16
.\run_test.bat Project2 alu
.\run_test.bat Project2 add32
.\run_test.bat Project2 alu32
```

The runner compiles `Project1/src` and `Project2/src` together with the testbench. Output goes to `Project2/sim/` (ignored by Git).
