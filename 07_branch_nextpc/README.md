# 07_branch_nextpc: Branch, Jump and Next-PC Logic

## What happens here

Programs need loops and decisions, so the next instruction is not always the one that follows. `BranchCond` uses the ALU's comparison result to decide whether a branch is taken. `NextPc` then picks `PC + 4`, the branch or JAL target, or the JALR target.

## Details

This part decides whether a branch is taken and works out the next value of the program counter. Both modules are plain Verilog with no dependencies on the other projects.

| Module | File | Purpose |
|---|---|---|
| `BranchCond` | `src/branch_cond.v` | `branch` + `funct3` + ALU flags gives `branch_taken` |
| `NextPc` | `src/next_pc.v` | Picks the next PC, and outputs `pc_plus4` for the JAL/JALR link value |

## BranchCond

```text
BranchCond(branch, funct3[2:0], zero, alu_lsb) -> branch_taken
```

The ALU compares rs1 and rs2 (the operation comes from the ALU control in 05_control_unit), and `BranchCond` reads the result:

| Instruction | `funct3` | ALU operation | Taken when |
|---|---|---|---|
| BEQ | `000` | SUB | `zero == 1` |
| BNE | `001` | SUB | `zero == 0` |
| BLT | `100` | SLT | `alu_out[0] == 1` |
| BGE | `101` | SLT | `alu_out[0] == 0` |
| BLTU | `110` | SLTU | `alu_out[0] == 1` |
| BGEU | `111` | SLTU | `alu_out[0] == 0` |

`alu_lsb` is `alu_out[0]`. `branch_taken` is 0 when `branch = 0` and for the invalid `funct3` values `010` and `011`.

## NextPc

```text
NextPc(pc, imm, alu_out, branch_taken, jump, jalr) -> pc_plus4, next_pc
```

| Case | `next_pc` |
|---|---|
| JALR | `alu_out & ~1` (the ALU computed `rs1 + imm_I`, bit 0 is cleared) |
| JAL or taken branch | `pc + imm` (B-type or J-type immediate, separate adder) |
| Anything else | `pc + 4` |

The priority is JALR, then JAL or a taken branch, then PC + 4. `pc_plus4` is always `pc + 4`; it is the value JAL and JALR write into `rd`. `pc + imm` has its own adder because the ALU is busy comparing the registers during a branch.

## Testing (`tb/`)

| Testbench | Checks | What it covers |
|---|---|---|
| `branch_cond_tb.v` | 528 | Every `funct3` across an 8 x 8 grid of operand pairs. `zero` and `alu_lsb` are worked out the way the ALU would (SUB zero flag, SLT, SLTU) and the result is compared with the real definition of each branch. `branch = 0` always means not taken |
| `next_pc_tb.v` | 11 | Normal PC + 4, branch not taken, branch taken forward and backward, JAL forward and backward, JALR with an aligned target and with bit 0 cleared, and wraparound of PC + 4 at 2^32 and of a branch target below 0 (values taken from real assembled instructions) |

## Running the tests

From the repository root in PowerShell:

```powershell
.\run_test.bat 07_branch_nextpc branch_cond
.\run_test.bat 07_branch_nextpc next_pc
```
