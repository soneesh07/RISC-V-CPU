# Project 7: Branch / Jump / Next-PC Logic

Decides whether a branch is taken and computes the next program counter.

| | |
|---|---|
| **Roadmap part** | Part 9 (PC / branch / jump logic) |
| **Depends on** | Nothing (self-contained, plain Verilog) |
| **Used by** | Project 8 (`BranchCond` and `NextPc` in the CPU) |
| **Test modules** | `branch_cond`, `next_pc` |

## Modules (`src/`)

| Module | File | Purpose |
|---|---|---|
| `BranchCond` | `branch_cond.v` | `branch` + `funct3` + ALU flags -> `branch_taken` |
| `NextPc` | `next_pc.v` | Chooses the next PC; also outputs `pc_plus4` for the JAL/JALR link value |

### BranchCond

```text
BranchCond(branch, funct3[2:0], zero, alu_lsb) -> branch_taken
```

The ALU compares rs1 and rs2 (operation chosen by `AluControl`, Project 5); `BranchCond` interprets the result:

| Instruction | `funct3` | ALU operation | Taken when |
|---|---|---|---|
| BEQ | `000` | SUB | `zero == 1` |
| BNE | `001` | SUB | `zero == 0` |
| BLT | `100` | SLT | `alu_out[0] == 1` |
| BGE | `101` | SLT | `alu_out[0] == 0` |
| BLTU | `110` | SLTU | `alu_out[0] == 1` |
| BGEU | `111` | SLTU | `alu_out[0] == 0` |

`branch_taken = 0` when `branch = 0` and for invalid `funct3` (`010`, `011`). `alu_lsb` is `alu_out[0]`.

### NextPc

```text
NextPc(pc, imm, alu_out, branch_taken, jump, jalr) -> pc_plus4, next_pc
```

| Case | `next_pc` |
|---|---|
| JALR | `alu_out & ~1` (ALU computed `rs1 + imm_I`; bit 0 is cleared) |
| JAL or taken branch | `pc + imm` (B-type or J-type immediate, separate adder) |
| Otherwise | `pc + 4` |

Priority: JALR, then JAL / taken branch, then PC + 4. `pc_plus4` is always `pc + 4`; it is the value JAL and JALR write to `rd`. A separate adder computes `pc + imm` because the ALU is busy comparing operands during a branch.

## Verification (`tb/`)

| Testbench | Checks | Covers |
|---|---|---|
| `branch_cond_tb.v` | 528 | Every `funct3`, an 8 x 8 grid of operand pairs x 8 `funct3` values, with `zero` / `alu_lsb` derived the way the ALU would (SUB zero flag, SLT, SLTU), compared with the architectural definition of each branch; `branch = 0` always gives not-taken |
| `next_pc_tb.v` | 11 | Normal PC + 4, branch not taken, branch taken forward and backward, JAL forward and backward, JALR with an aligned target and with bit 0 cleared, wraparound of PC + 4 at 2^32 and of the branch target below 0 (values match real assembled instructions from Projects 4 and 5) |

## Running the tests

From the repository root (PowerShell):

```powershell
.\run_test.bat Project7 branch_cond
.\run_test.bat Project7 next_pc
```
