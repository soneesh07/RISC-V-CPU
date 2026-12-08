# 02_alu: Arithmetic and the ALU

## What happens here

The ALU does the CPU's arithmetic and logic. Half adders make full adders, and full adders chained bit by bit make a ripple-carry adder: each carry feeds the next bit. `Alu32` places that adder next to the logic, shift and compare operations, and the 4-bit `alu_ctrl` picks which result comes out. It serves normal instructions, load and store addresses, and branch comparisons.

## Details

Adders and two ALUs. First the 16-bit Hack ALU from Nand2Tetris, then the 32-bit RV32I ALU (`Alu32`) that the CPU actually uses.

```text
01_logic_gates gates
   |-- Halfadder -- Fulladder -- Add16 -- Inc16 -- Alu (Hack, 16-bit)
   `-- Fulladder x32 -- Add32c -- Add32
                          `----- Alu32 (RV32I, 32-bit)
```

## Modules (`src/`)

| Module | Function |
|---|---|
| `Halfadder` | Adds two bits: `sum = a ^ b`, `carry = a & b` |
| `Fulladder` | Adds two bits and a carry-in (two half adders and an OR) |
| `Add16` | 16-bit ripple-carry adder |
| `Inc16` | Adds 1 to a 16-bit value |
| `Alu` | Hack ALU: 16-bit, six control bits, 18 functions, `zr` and `ng` flags |
| `Add32c` | 32-bit ripple-carry adder with carry-in and carry-out |
| `Add32` | 32-bit adder without carry-in (`Add32c` with `cin = 0`) |
| `Alu32` | RV32I ALU: 10 operations and a zero flag |

## Alu32

```text
Alu32(a[31:0], b[31:0], alu_ctrl[3:0]) -> out[31:0], zero
```

| `alu_ctrl` | Operation | Result |
|---|---|---|
| `0000` | ADD | `a + b` |
| `0001` | SUB | `a - b` (done as `a + ~b + 1` on the same adder) |
| `0010` | AND | `a & b` |
| `0011` | OR | `a \| b` |
| `0100` | XOR | `a ^ b` |
| `0101` | SLL | `a << b[4:0]` |
| `0110` | SRL | `a >> b[4:0]` (logical) |
| `0111` | SRA | `a >>> b[4:0]` (arithmetic, keeps the sign) |
| `1000` | SLT | 1 if `a < b` signed, else 0 |
| `1001` | SLTU | 1 if `a < b` unsigned, else 0 |

- `zero` is 1 when `out == 0`.
- Only the low 5 bits of `b` are used as the shift amount.
- ADD and SUB share one adder: for SUB, `b` is inverted with XOR gates and the carry-in is set to 1.
- Branches use it like this: BEQ/BNE do SUB and look at `zero`; BLT/BGE do SLT and BLTU/BGEU do SLTU and look at `out[0]`.
- The `alu_ctrl` encoding is the one the control unit (05_control_unit) produces.

## Hack ALU (`Alu`)

Inputs `a` and `b` (16-bit) and control bits `zx nx zy ny f no`. The inputs are optionally zeroed and negated, then either ANDed or added (`f`), and the result is optionally negated (`no`).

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

Flags: `zr` is 1 when `out == 0`, and `ng` is `out[15]` (negative in two's complement).

## Testing (`tb/`)

| Testbench | What it checks |
|---|---|
| `halfadder_tb.v` | All 4 input combinations |
| `fulladder_tb.v` | All 8 input combinations |
| `add16_tb.v` | Addition and carry cases |
| `inc16_tb.v` | Normal, boundary and wraparound |
| `alu_tb.v` | All 18 Hack ALU functions, checking `out`, `zr` and `ng` |
| `add32_tb.v` | Zero, basic sums, max + 0, carry from bit 15 into bit 16, carry through the upper half and all 32 bits, max + max, alternating patterns, mixed values |
| `alu32_tb.v` | Every operation with edge cases such as `-2^31 < 0`, signed vs unsigned comparison, and the zero flag |

## Running the tests

From the repository root in PowerShell:

```powershell
.\run_test.bat 02_alu halfadder
.\run_test.bat 02_alu fulladder
.\run_test.bat 02_alu add16
.\run_test.bat 02_alu inc16
.\run_test.bat 02_alu alu
.\run_test.bat 02_alu add32
.\run_test.bat 02_alu alu32
```
