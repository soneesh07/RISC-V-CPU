# Project 7: Branch / Jump / Next-PC Logic

| Module | File | Purpose |
|---|---|---|
| `BranchCond` | `src/branch_cond.v` | `branch` + `funct3` + ALU `zero` / `alu_out[0]` -> `branch_taken` (BEQ, BNE, BLT, BGE, BLTU, BGEU) |
| `NextPc` | `src/next_pc.v` | Chooses next PC: PC+4, PC+imm (taken branch, JAL) or `(rs1+imm) & ~1` (JALR). Also outputs `pc_plus4` for the rd write-back of JAL/JALR |

| Instruction | Taken when | Next PC |
|---|---|---|
| BEQ / BNE | `zero` / `~zero` | PC + imm_B |
| BLT / BGE, BLTU / BGEU | `alu_out[0]` / `~alu_out[0]` | PC + imm_B |
| JAL | always | PC + imm_J |
| JALR | always | `alu_out & ~1` |

Priority: JALR, then JAL / taken branch, then PC+4.

```text
.\run_test.bat Project7 branch_cond
.\run_test.bat Project7 next_pc
```
