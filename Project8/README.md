# Project 8: RV32I Single-Cycle CPU

`Rv32iCpu` connects every earlier part into a working processor. Every instruction completes in one clock cycle.

| | |
|---|---|
| **Roadmap part** | Part 10 (CPU integration) and Part 11 (verification) |
| **Depends on** | Projects 1-7 |
| **Used by** | Project 9 (real programs); later: memory map, FPGA |
| **Test module** | `cpu` |

## Module (`src/rv32i_cpu.v`)

```text
Rv32iCpu #(PROGRAM = "") (clk, rst)
    -> dbg_pc, dbg_instr, dbg_reg_write, dbg_rd, dbg_wb
```

| Port / parameter | Meaning |
|---|---|
| `PROGRAM` | Hex file loaded into instruction memory (one 32-bit word per line) |
| `clk` | Clock |
| `rst` | Synchronous reset: forces the PC to 0 |
| `dbg_pc`, `dbg_instr` | Current PC and instruction |
| `dbg_reg_write`, `dbg_rd`, `dbg_wb` | Register write being committed this cycle (used by testbenches) |

### Datapath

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
| Fetch | `PC` (loaded with `next_pc` every cycle, reset to 0), `InstrMem` | Projects 3, 6 |
| Decode | `InstrDecoder`, `ImmGen`, `ControlUnit` | Projects 4, 5 |
| Register file | `Regfile` | Project 3 |
| Execute | `Alu32` | Project 2 |
| Memory | `DataMem` (LW / SW) | Project 6 |
| Next PC | `BranchCond`, `NextPc` | Project 7 |

Datapath selects:

- ALU input A (`alu_src_a`): `00` rs1, `01` PC (AUIPC), `10` constant 0 (LUI).
- ALU input B (`alu_src_b`): `0` rs2, `1` immediate.
- Write-back (`result_src`): `00` ALU result, `01` memory data (LW), `10` PC + 4 (JAL / JALR).
- Next PC: PC + 4, or PC + immediate (taken branch, JAL), or `(rs1 + imm) & ~1` (JALR).

### Supported instructions

ADD SUB AND OR XOR SLL SRL SRA SLT SLTU, ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI, LW SW, BEQ BNE BLT BGE BLTU BGEU, JAL JALR, LUI AUIPC.

Not supported: LB LH LBU LHU SB SH, FENCE, ECALL, EBREAK, CSR, M/A/F/D. Unknown opcodes execute as a NOP.

## Verification

`tb/cpu_tb.v` runs `tb/test_prog.hex` (listing in `tb/test_prog.asm`). The program uses every supported instruction type: R-type and I-type ALU operations, shifts, SLT/SLTU, LUI, AUIPC, SW/LW, taken and not-taken branches of all six kinds (forward and backward), a loop, JAL, JALR (including a target with bit 0 set), and a write to x0.

Every register write the CPU commits is recorded in a shadow register file. At the end the testbench compares:

- all 32 registers,
- the two stored words in data memory (`mem[0x100]`, `mem[0x104]`),
- the final PC (the program ends in a `jal x0, Lend` halt loop),

against a software RV32I reference model.

**Result:** `Rv32iCpu Test: 35/35 PASSED` (32 registers + 2 memory words + final PC).

## Running the test

From the repository root (PowerShell, Icarus Verilog on PATH):

```powershell
.\run_test.bat Project8 cpu
```

A passing run ends with `ALL TESTS PASSED`. You will see a harmless warning `$readmemh ... Not enough words in the file for the requested range [0:1023]`: the program is shorter than the 1024-word instruction memory and the rest is filled with NOPs.

## Limitations / next steps

- No byte/halfword loads and stores yet (LB LH LBU LHU SB SH).
- No memory-mapped I/O yet (Part 13), no FPGA top module (Part 14).
- Waveform (GTKWave) analysis of the CPU is still to do.
