# 04_decoder_immgen: Instruction Decoder and Immediate Generator

## What happens here

An instruction is a 32-bit number. The decoder cuts it into fields: which operation (`opcode`, `funct3`, `funct7`) and which registers (`rs1`, `rs2`, `rd`). Constants are scattered across the instruction in a different layout for each format, so `ImmGen` gathers those bits and sign-extends them to 32 bits. Both feed the control unit and the CPU.

## Details

Uses `Mux8way32` from 01_logic_gates; used by the control unit (05_control_unit) and the CPU (08_cpu_single_cycle).

RV32I front-end blocks of the CPU, written in Verilog:

| Module | File | Purpose |
|---|---|---|
| `InstrDecoder` | `src/instr_decoder.v` | Splits a 32-bit instruction into opcode, rd, funct3, rs1, rs2 and funct7 |
| `ImmGen` | `src/ImmGen.v` | Extracts and sign-extends the immediate for each instruction format |

## Instruction formats

```text
        31      25 24   20 19   15 14  12 11     7 6      0
R-type  | funct7  | rs2   | rs1   |funct3| rd     | opcode |
I-type  |      imm[11:0]  | rs1   |funct3| rd     | opcode |
S-type  | imm[11:5]| rs2  | rs1   |funct3| imm[4:0]| opcode |
B-type  |imm[12|10:5]| rs2| rs1   |funct3|imm[4:1|11]| opcode |
U-type  |            imm[31:12]           | rd     | opcode |
J-type  |   imm[20|10:1|11|19:12]         | rd     | opcode |
```

## InstrDecoder

Pure wiring. Every format uses the same bit positions:

| Output | Bits |
|---|---|
| `opcode` | `inst[6:0]` |
| `rd` | `inst[11:7]` |
| `funct3` | `inst[14:12]` |
| `rs1` | `inst[19:15]` |
| `rs2` | `inst[24:20]` |
| `funct7` | `inst[31:25]` |

The decoder reports the raw bits at each position and does not know the format. In some formats those bits are immediate bits (for example, `rd` is `imm[4:0]` in S-type, and the rs1/rs2/funct fields are immediate bits in U- and J-type). The control unit decides which fields matter.

## ImmGen

Inputs: `inst[31:0]`, `imm_sel[2:0]`. Output: `imm[31:0]`.

| `imm_sel` | Format | Immediate |
|---|---|---|
| `000` | R | `0` |
| `001` | I | `sign_ext(inst[31:20])` |
| `010` | S | `sign_ext({inst[31:25], inst[11:7]})` |
| `011` | B | `sign_ext({inst[31], inst[7], inst[30:25], inst[11:8], 1'b0})` |
| `100` | U | `{inst[31:12], 12'b0}` |
| `101` | J | `sign_ext({inst[31], inst[19:12], inst[20], inst[30:21], 1'b0})` |
| `110`, `111` | unused | `0` |

Immediate ranges: I and S are -2048 to 2047, B is -4096 to 4094 (even), J is -1048576 to 1048574 (even). The sign bit is always `inst[31]`.

Implementation: all six immediates are built in parallel and selected with `Mux8way32` from 01_logic_gates.

## Verification

| Testbench | Checks | What it covers |
|---|---|---|
| `tb/instr_decoder_tb.v` | 15 | Synthetic patterns (all different, all zeros, all ones) and 10 real instructions assembled with the GNU RISC-V assembler |
| `tb/ImmGen_tb.v` | 1032 | 29 real assembled instructions at the edge values of each format, 1000 randomized encode-and-recover checks (200 per format, random values in all non-immediate bits), and the unused `imm_sel` values |

In the encode-and-recover test, the testbench builds an instruction from a chosen immediate using the field layout from the RISC-V spec, and `ImmGen` must return the same value. This catches swapped, missing or wrongly extended bits.

I also planted deliberate wiring bugs (swapped B-type bits, wrong J-type bit, S-type low bits, zero-extension instead of sign-extension, shifted U-type field, wrong `rs2` slice) and confirmed every one is caught and gives a non-zero exit code.

Both testbenches exit with a non-zero code on failure (`$fatal`, the only SystemVerilog feature used).

### Running the tests

```text
run_test.bat 04_decoder_immgen instr_decoder
run_test.bat 04_decoder_immgen ImmGen
```

PowerShell needs the prefix: `.\run_test.bat 04_decoder_immgen ImmGen`. A passing run ends with `ALL TESTS PASSED`.

## Notes for the next stage

- `imm_sel` values match `ImmSel` in the control signal table for the control unit (05_control_unit).
- For `srai`, the I-type immediate includes the funct7 bits (for example `0x403` for `srai x4, x5, 3`). The ALU only uses `b[4:0]` as the shift amount, so this is fine.
