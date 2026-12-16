# 32-bit RISC-V CPU

![test](https://github.com/soneesh07/RISC-V-CPU/actions/workflows/test.yml/badge.svg)

An RV32I processor in Verilog, built from logic gates upwards: a single-cycle CPU, a small computer with memory-mapped I/O, and a 5-stage pipelined version. It starts from the Nand2Tetris digital-design projects (1-3) and is verified in simulation only.

## At a glance

| | |
|---|---|
| ISA | RV32I, 37 base instructions (see below) |
| Built from | a NAND gate upwards (Nand2Tetris projects 1-3), 54 RTL modules |
| Versions | single-cycle CPU, memory-mapped I/O computer, 5-stage pipelined CPU |
| Pipeline | forwarding, load-use stalls, branch flushing |
| Pipeline vs single-cycle | same results on 6 programs; CPI 1.43 vs 1.00 |
| Verification | 60 self-checking testbenches in Icarus Verilog, run by GitHub Actions CI |

## Folders

| Folder | What's in it |
|---|---|
| [`01_logic_gates/`](01_logic_gates/README.md) | Boolean logic: gates, muxes, demuxes, decoder |
| [`02_alu/`](02_alu/README.md) | Adders and the ALUs (16-bit Hack ALU and the 32-bit RV32I `Alu32`) |
| [`03_registers_memory/`](03_registers_memory/README.md) | Flip-flops, registers, RAM, the 32-bit PC and the 32 x 32 register file |
| [`04_decoder_immgen/`](04_decoder_immgen/README.md) | Instruction decoder and immediate generator |
| [`05_control_unit/`](05_control_unit/README.md) | Control unit (main control and ALU control) |
| [`06_memory_system/`](06_memory_system/README.md) | Instruction memory and data memory |
| [`07_branch_nextpc/`](07_branch_nextpc/README.md) | Branch condition and next-PC logic |
| [`08_cpu_single_cycle/`](08_cpu_single_cycle/README.md) | The single-cycle CPU (`Rv32iCpu`) |
| [`09_test_programs/`](09_test_programs/README.md) | Running real programs on the CPU |
| [`10_computer_io/`](10_computer_io/README.md) | Memory map, RAM and memory-mapped I/O: a complete computer |
| [`11_cpu_pipeline/`](11_cpu_pipeline/README.md) | 5-stage pipelined CPU (`Rv32iPipelineCpu`) with forwarding, load-use stalls and branch flushing, verified against the single-cycle CPU, with a CPI comparison, and a pipelined version of the computer with memory-mapped I/O |

Every folder has its own README with the modules, how they work, and how to run their tests.

## How the CPU fits together

```text
PC -> Instruction Memory -> Decoder / Immediate Generator / Control Unit
   -> Register File -> ALU -> Data Memory -> write-back -> Register File
        Branch logic + Next-PC logic feed the new address back into the PC
```

The next PC is `PC + 4`, or `PC + imm` for a taken branch or JAL, or `(rs1 + imm) & ~1` for JALR.

### The 5-stage pipeline

```mermaid
flowchart LR
  IF["IF<br/>fetch"] --> ID["ID<br/>decode, register read"]
  ID --> EX["EX<br/>ALU, branch"]
  EX --> MEM["MEM<br/>data memory"]
  MEM --> WB["WB<br/>write back"]
  MEM -. "forwarding" .-> EX
  WB -. "forwarding" .-> EX
  ID -. "load-use stall" .-> IF
  EX -. "taken branch / jump: flush and redirect PC" .-> IF
```

Forwarding passes results from later stages back to the ALU inputs, a load followed by a dependent instruction stalls the front of the pipeline, and a taken branch or jump flushes the instructions fetched after it. Datapath and hazard details are in [`11_cpu_pipeline/`](11_cpu_pipeline/README.md).

## Supported instructions

37 base instructions:

| Group | Instructions |
|---|---|
| R-type ALU | ADD SUB AND OR XOR SLL SRL SRA SLT SLTU |
| I-type ALU | ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI |
| Loads / stores | LB LH LW LBU LHU SB SH SW |
| Branches | BEQ BNE BLT BGE BLTU BGEU |
| Jumps | JAL JALR |
| Upper immediates | LUI AUIPC |

Not supported yet: FENCE, ECALL, EBREAK, CSR instructions, and the M/A/F/D extensions.

## Results

- The single-cycle CPU runs its test programs and its end-to-end test correctly.
- The pipeline matches it on six programs, with a CPI of 1.43 against 1.00. Clock period has not been measured, so no speedup is claimed.
- Expected values for the program tests came from an external RISC-V reference that is not in this repository.

## Running the tests

Install [Icarus Verilog](https://steveicarus.github.io/iverilog/). From the repository root:

```text
./run_all.sh                         # every testbench (Linux or Git Bash); also run by CI
.\run_test.bat 02_alu alu32          # one testbench (Windows PowerShell)
```

Each folder README lists its test names.

## Known limitations

- Verified in simulation only: no FPGA run, and no clock-period or timing measurement, so no frequency or speedup figure is claimed.
- Data accesses must be aligned.
- Instructions not supported: FENCE, ECALL, EBREAK, CSR, and the M/A/F/D extensions.

## License

MIT, see [LICENSE](LICENSE).
