# Project 8: RV32I Single-Cycle CPU

This is where everything comes together. `Rv32iCpu` connects all the earlier parts into a working processor in which every instruction finishes in one clock cycle.

```text
Rv32iCpu #(PROGRAM = "") (clk, rst)
    -> dbg_pc, dbg_instr, dbg_reg_write, dbg_rd, dbg_wb
```

| Port / parameter | Meaning |
|---|---|
| `PROGRAM` | Hex file loaded into instruction memory (one 32-bit word per line) |
| `clk` | Clock |
| `rst` | Reset: forces the PC to 0 |
| `dbg_pc`, `dbg_instr` | Current PC and instruction |
| `dbg_reg_write`, `dbg_rd`, `dbg_wb` | The register write being committed this cycle (used by the testbenches) |

## Datapath

```text
PC -> InstrMem -> InstrDecoder -> ControlUnit -> control signals
                       |             ImmGen
                       v
                   Regfile (rs1, rs2) -> ALU -> DataMem -> write-back -> Regfile (rd)
                                          |
                          BranchCond + NextPc -> next PC -> PC
```

| Stage | Modules | From |
|---|---|---|
| Fetch | `PC` (loaded with the next PC every cycle, reset to 0), `InstrMem` | Projects 3, 6 |
| Decode | `InstrDecoder`, `ImmGen`, `ControlUnit` | Projects 4, 5 |
| Registers | `Regfile` | Project 3 |
| Execute | `Alu32` | Project 2 |
| Memory | `DataMem` (LW, SW) | Project 6 |
| Next PC | `BranchCond`, `NextPc` | Project 7 |

The selectors:

- ALU input A (`alu_src_a`): `00` rs1, `01` PC (for AUIPC), `10` constant 0 (for LUI).
- ALU input B (`alu_src_b`): `0` rs2, `1` immediate.
- Write-back (`result_src`): `00` ALU result, `01` memory data (LW), `10` PC + 4 (JAL and JALR).
- Next PC: `PC + 4`, or `PC + immediate` (taken branch, JAL), or `(rs1 + imm) & ~1` (JALR).

## Supported instructions

ADD SUB AND OR XOR SLL SRL SRA SLT SLTU, ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI, LW SW, BEQ BNE BLT BGE BLTU BGEU, JAL JALR, LUI AUIPC.

Not supported yet: LB LH LBU LHU SB SH, FENCE, ECALL, EBREAK, CSR and the M/A/F/D extensions. An unknown opcode runs as a NOP.

## Testing

`tb/cpu_tb.v` runs `tb/test_prog.hex` (the listing is in `tb/test_prog.asm`). The program uses every kind of supported instruction: R-type and I-type ALU operations, shifts, SLT and SLTU, LUI, AUIPC, SW and LW, taken and not-taken branches of all six kinds (forward and backward), a small loop, JAL, JALR (including a target with bit 0 set) and a write to x0.

The testbench records every register write the CPU commits in a shadow register file. At the end it compares:

- all 32 registers,
- the two stored words in data memory (`mem[0x100]` and `mem[0x104]`),
- the final PC (the program ends in a `jal x0, Lend` loop),

against a software model of RV32I.

Result: `Rv32iCpu Test: 35/35 PASSED` (32 registers, 2 memory words and the final PC).

## Running the test

From the repository root in PowerShell:

```powershell
.\run_test.bat Project8 cpu
```

A good run ends with `ALL TESTS PASSED`. The `Not enough words in the file for the requested range [0:1023]` warning is harmless: the program is shorter than the 1024-word instruction memory and the rest is NOPs.

## Still to do

- Byte and halfword loads and stores (LB LH LBU LHU SB SH).
- Memory map and memory-mapped I/O, then an FPGA top module.
- GTKWave waveform analysis of the CPU.
