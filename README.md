# 32-bit RISC-V CPU

My RV32I RISC-V processor in Verilog, built from the ground up: logic gates, adders, ALU, registers, instruction decoder, control unit, memories, branch logic, and finally a complete single-cycle CPU that runs real programs.

I started with the Nand2Tetris digital-design projects (Projects 1-3) as the foundation, then moved on to RISC-V (Projects 4-10). Everything is verified in simulation (there is no FPGA board).

**Where it stands:** the single-cycle CPU works. Every module passes its testbench, the full CPU passes its end-to-end test (35/35 checks), and five real programs (Fibonacci, array sum/max, multiplication, bubble sort, byte and string operations) run correctly on it. Byte and halfword loads and stores are included, and the CPU's waveforms can be inspected in GTKWave. 10_computer_io adds a memory map with RAM and memory-mapped I/O (LEDs, switches, a debug console), and a program that prints `Hello, RV32I!` through it. 11_cpu_pipeline adds a 5-stage pipelined version of the CPU that gives the same results on all six programs, at a CPI of 1.43 (the single-cycle CPU is 1.00).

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
| [`09_assembler_programs/`](09_assembler_programs/README.md) | Running real programs on the CPU |
| [`10_computer_io/`](10_computer_io/README.md) | Memory map, RAM and memory-mapped I/O: a complete computer |
| [`11_cpu_pipeline/`](11_cpu_pipeline/README.md) | 5-stage pipelined CPU (`Rv32iPipelineCpu`) with forwarding, load-use stalls and branch flushing, verified against the single-cycle CPU, with a CPI comparison |

Every folder has its own README with the modules, how they work, and how to run their tests.

## How the CPU fits together

```text
PC -> Instruction Memory -> Decoder / Immediate Generator / Control Unit
   -> Register File -> ALU -> Data Memory -> write-back -> Register File
        Branch logic + Next-PC logic feed the new address back into the PC
```

The next PC is `PC + 4`, or `PC + imm` for a taken branch or JAL, or `(rs1 + imm) & ~1` for JALR.

## Supported instructions

| Group | Instructions |
|---|---|
| R-type ALU | ADD SUB AND OR XOR SLL SRL SRA SLT SLTU |
| I-type ALU | ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI |
| Loads / stores | LB LH LW LBU LHU SB SH SW |
| Branches | BEQ BNE BLT BGE BLTU BGEU |
| Jumps | JAL JALR |
| Upper immediates | LUI AUIPC |

Not supported yet: FENCE, ECALL, EBREAK, CSR instructions, and the M/A/F/D extensions.

## Running the tests

I use [Icarus Verilog](https://steveicarus.github.io/iverilog/) for simulation. From the repository root in PowerShell:

```powershell
.\run_test.bat ProjectN MODULE
```

For example:

```powershell
.\run_test.bat 02_alu alu32          # RV32I ALU
.\run_test.bat 03_registers_memory regfile        # register file
.\run_test.bat 04_decoder_immgen ImmGen         # immediate generator
.\run_test.bat 05_control_unit control_unit   # control unit
.\run_test.bat 06_memory_system data_mem       # data memory
.\run_test.bat 07_branch_nextpc next_pc        # next-PC logic
.\run_test.bat 08_cpu_single_cycle cpu            # full CPU
.\run_test.bat 09_assembler_programs programs       # real programs on the CPU
.\run_test.bat 10_computer_io computer      # CPU + memory map + I/O
.\run_test.bat 11_cpu_pipeline verify        # pipeline vs single-cycle on six programs + CPI table
```

The module names for each project are listed in that project's README. The testbenches print `PASS` or `FAIL` for every check and return a non-zero exit code if anything fails, so a good run ends with `ALL TESTS PASSED`.

Current results:

| Test | Result |
|---|---|
| `08_cpu_single_cycle cpu` | 35/35 checks passed |
| `09_assembler_programs programs` | all five programs pass, 0 mismatches |
| `10_computer_io addr_decoder` / `io_regs` / `computer` | 82120/82120, 45/45, 4 programs 0 mismatches |
| `06_memory_system data_mem` | 83/83 checks passed |
| `05_control_unit main_control` / `control_unit` | 319/319 and 48/48 checks passed |
| `11_cpu_pipeline verify` | six programs match the single-cycle CPU and the reference values typed into the testbench; pipeline CPI 1.43 (965 instructions in 1382 cycles) |

The test programs are written into the instruction memory by the testbenches themselves (machine code with the assembly in the comments). The rest of the 1024-word instruction memory stays NOP.

## Design notes

- Single-cycle design: each instruction finishes in one clock cycle. Pipelining only comes after this version is fully verified.
- The PC increases by 4 because RV32I is byte-addressed and instructions are 4 bytes.
- Data memory is byte-addressable and little-endian, with byte, halfword and word access. Halfword and word accesses must be aligned.
- 10_computer_io puts an address decoder between the CPU and the memories: RAM at `0x0`, I/O registers at `0x10000000`, everything else unmapped (reads 0, writes ignored). The I/O registers take word access only.
- Branches use a separate `PC + immediate` adder, because the ALU is busy comparing the two registers.
- SUB reuses the ALU's adder (`a + ~b + 1`), which is why the adder has a carry-in.
- Every module has a self-checking testbench. The program tests compare against expected values computed with an external RISC-V reference, which is not part of this repository.

## Roadmap

| Step | Status |
|---|---|
| Nand2Tetris Projects 1-3 | Done |
| 32-bit datapath, ALU, register file | Done |
| Decoder, immediate generator, control unit | Done |
| Memories and branch / next-PC logic | Done |
| Single-cycle CPU | Done |
| Real programs | Done |
| GTKWave waveform analysis of the CPU | Done |
| Byte and halfword loads/stores (LB LH LBU LHU SB SH) | Done |
| Memory map and basic I/O | Done |
| 5-stage pipeline (forwarding, load-use stall, branch flush) | Done |

## License

No license has been specified yet.
