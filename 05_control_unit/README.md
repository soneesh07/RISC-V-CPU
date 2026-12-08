# 05_control_unit: Control Unit

## What happens here

The control unit turns the decoded fields into the switches of the datapath: whether to write a register, which values enter the ALU, which ALU operation runs, whether memory is read or written, and whether this is a branch or jump. `MainControl` looks mainly at the opcode, and `AluControl` picks the exact ALU operation.

## Details

Used by the CPU (08_cpu_single_cycle); the full-instruction test also uses the decoder from 04_decoder_immgen.

RV32I control logic for the single-cycle CPU, written in Verilog.

| Module | File | Purpose |
|---|---|---|
| `MainControl` | `src/main_control.v` | Opcode to datapath control signals |
| `AluControl` | `src/alu_control.v` | `alu_op` + `funct3` + `funct7` to the 4-bit ALU operation |
| `ControlUnit` | `src/control_unit.v` | Wraps both: opcode, funct3, funct7 in, all control signals out |

```text
instruction -> InstrDecoder (04_decoder_immgen) -> opcode ---------------> MainControl --+--> control signals
                                          funct3, funct7 --+                    |
                                                           +--> AluControl <-- alu_op
                                                                    |
                                                                 alu_ctrl
```

## Supported instructions

| Group | Instructions |
|---|---|
| R-type ALU | ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU |
| I-type ALU | ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI |
| Loads / stores | LB, LH, LW, LBU, LHU, SB, SH, SW |
| Branches | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Jumps | JAL, JALR |
| Upper immediates | LUI, AUIPC |

Not supported: FENCE, ECALL, EBREAK, CSR instructions and the M/A/F/D extensions. Unknown opcodes act as a NOP (every control signal is 0).

`funct3` only matters for loads and stores, where it is the access size. Valid loads are `000` LB, `001` LH, `010` LW, `100` LBU and `101` LHU; valid stores are `000` SB, `001` SH and `010` SW. A load or store with any other `funct3` (for example the RV64 instructions LD, LWU and SD) is not RV32I, so it is a NOP like an unknown opcode. `MainControl` therefore takes `funct3` as an input and `ControlUnit` passes it through. The size itself is applied by `DataMem` (06_memory_system), which gets `funct3` straight from the decoder.

## Control signals

| Signal | Width | Meaning |
|---|---|---|
| `reg_write` | 1 | Write the result to rd (writes to x0 are ignored by the register file) |
| `alu_src_a` | 2 | `00` rs1, `01` PC, `10` constant 0 |
| `alu_src_b` | 1 | `0` rs2, `1` immediate |
| `imm_sel` | 3 | `000` none, `001` I, `010` S, `011` B, `100` U, `101` J (same encoding as `ImmGen`) |
| `alu_ctrl` | 4 | ALU operation (table below) |
| `mem_read` | 1 | Data memory read enable |
| `mem_write` | 1 | Data memory write enable |
| `result_src` | 2 | Value written to rd: `00` ALU result, `01` memory data, `10` PC + 4 |
| `branch` | 1 | Instruction is a conditional branch |
| `jump` | 1 | Instruction is JAL |
| `jalr` | 1 | Instruction is JALR |

`alu_op` (2 bits) is the internal link from `MainControl` to `AluControl`: `00` force ADD, `01` branch, `10` R-type, `11` I-type.

## Main control table (by opcode)

| Instruction class | opcode | reg_write | alu_src_a | alu_src_b | imm_sel | alu_op | mem_read | mem_write | result_src | branch | jump | jalr |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| R-type | `0110011` | 1 | 00 | 0 | 000 | 10 | 0 | 0 | 00 | 0 | 0 | 0 |
| I-type ALU | `0010011` | 1 | 00 | 1 | 001 | 11 | 0 | 0 | 00 | 0 | 0 | 0 |
| LOAD | `0000011` | 1 | 00 | 1 | 001 | 00 | 1 | 0 | 01 | 0 | 0 | 0 |
| STORE | `0100011` | 0 | 00 | 1 | 010 | 00 | 0 | 1 | 00 | 0 | 0 | 0 |
| BRANCH | `1100011` | 0 | 00 | 0 | 011 | 01 | 0 | 0 | 00 | 1 | 0 | 0 |
| JAL | `1101111` | 1 | 00 | 0 | 101 | 00 | 0 | 0 | 10 | 0 | 1 | 0 |
| JALR | `1100111` | 1 | 00 | 1 | 001 | 00 | 0 | 0 | 10 | 0 | 0 | 1 |
| LUI | `0110111` | 1 | 10 | 1 | 100 | 00 | 0 | 0 | 00 | 0 | 0 | 0 |
| AUIPC | `0010111` | 1 | 01 | 1 | 100 | 00 | 0 | 0 | 00 | 0 | 0 | 0 |

The LOAD and STORE rows apply when `funct3` is a valid access size (see above); otherwise every signal is 0.

Signals that do not matter for an instruction are driven to 0.

## ALU control

`alu_ctrl` encoding (matches `Alu32` in 02_alu):

| `alu_ctrl` | Operation |
|---|---|
| `0000` | ADD |
| `0001` | SUB |
| `0010` | AND |
| `0011` | OR |
| `0100` | XOR |
| `0101` | SLL |
| `0110` | SRL |
| `0111` | SRA |
| `1000` | SLT |
| `1001` | SLTU |

| `alu_op` | funct3 | funct7[5] (`inst[30]`) | `alu_ctrl` |
|---|---|---|---|
| `00` | any | any | ADD |
| `01` | `000`, `001` (BEQ, BNE) | any | SUB |
| `01` | `100`, `101` (BLT, BGE) | any | SLT |
| `01` | `110`, `111` (BLTU, BGEU) | any | SLTU |
| `10` | `000` | 0 / 1 | ADD / SUB |
| `10` | `001` | any | SLL |
| `10` | `010` | any | SLT |
| `10` | `011` | any | SLTU |
| `10` | `100` | any | XOR |
| `10` | `101` | 0 / 1 | SRL / SRA |
| `10` | `110` | any | OR |
| `10` | `111` | any | AND |
| `11` | `000` | **ignored** | ADD (ADDI is never SUB) |
| `11` | `001` | any | SLL |
| `11` | `010` | any | SLT |
| `11` | `011` | any | SLTU |
| `11` | `100` | any | XOR |
| `11` | `101` | 0 / 1 | SRLI / SRAI |
| `11` | `110` | any | OR |
| `11` | `111` | any | AND |

**Pitfall:** for I-type ALU instructions, `inst[30]` is part of the immediate. For example `addi x1, x0, -1024` has `inst[30] = 1`. It must only separate SRLI from SRAI, and must never select SUB. An invalid branch `funct3` (`010`, `011`) falls back to ADD.

## Branches and jumps (for the next-PC logic)

| Instruction | ALU operation | Taken when |
|---|---|---|
| BEQ | SUB | `zero == 1` |
| BNE | SUB | `zero == 0` |
| BLT | SLT | `alu_out[0] == 1` |
| BGE | SLT | `alu_out[0] == 0` |
| BLTU | SLTU | `alu_out[0] == 1` |
| BGEU | SLTU | `alu_out[0] == 0` |

| Case | Next PC |
|---|---|
| Normal | PC + 4 |
| Branch taken | PC + imm_B (separate adder, because the ALU is busy comparing) |
| JAL | PC + imm_J (same separate adder) |
| JALR | `(rs1 + imm_I) & ~1` (computed by the ALU with ADD) |

JAL and JALR write PC + 4 to rd (`result_src = 10`).

## Datapath consequences

- ALU input A: 3-way select (rs1 / PC / 0).
- ALU input B: 2-way select (rs2 / immediate).
- Write-back: 3-way select (ALU result / memory data / PC + 4).
- A dedicated adder computes PC + immediate for branches and JAL.
- PC increments by 4.

## Verification

| Testbench | Checks | What it covers |
|---|---|---|
| `tb/main_control_tb.v` | 319 | One row per supported opcode, every `funct3` for LOAD (5 valid, 3 NOP) and STORE (3 valid, 5 NOP), all 8 `funct3` values for the other 7 supported opcodes (must make no difference), and all 119 unsupported opcodes with `funct3` 000 and 111 (must be NOP) |
| `tb/alu_control_tb.v` | 187 | Every `alu_op` / `funct3` / `funct7[5]` case, all 128 `funct7` values for ADDI (must always be ADD), branch and invalid-branch cases |
| `tb/control_unit_tb.v` | 48 | 46 real instructions assembled with the GNU RISC-V assembler (including `addi x1,x0,-1024`, `ecall`, `fence`, `lb lh lbu lhu sb sh`, and the RV64 `ld`, `lwu`, `sd`, which must be NOPs) plus two hand-encoded reserved load/store `funct3` values, passed through `InstrDecoder` and `ControlUnit`, checking all 11 control signals |

I also planted deliberate bugs (ADDI selecting SUB, SRLI/SRAI swapped, BLT using SLTU, LUI using the PC, STORE without `mem_write`, JALR with the wrong `result_src`, wrong LOAD `result_src`, SYSTEM opcode treated as R-type) and confirmed each one is caught and gives a non-zero exit code. The ADDI bug is caught in the full-instruction test only by the `addi x1,x0,-1024` vector, which is why that vector is there.

All testbenches exit with a non-zero code on failure (`$fatal`, the only SystemVerilog feature used).

### Running the tests

```text
.\run_test.bat 05_control_unit main_control
.\run_test.bat 05_control_unit alu_control
.\run_test.bat 05_control_unit control_unit
```

A passing run ends with `ALL TESTS PASSED`. These tests also compile `04_decoder_immgen/src` (the decoder) and `01_logic_gates/src`.
