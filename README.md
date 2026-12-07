# 32-bit RISC-V CPU

My RV32I RISC-V processor in Verilog, built from the ground up: logic gates, adders, ALU, registers, instruction decoder, control unit, memories, branch logic, and finally a complete single-cycle CPU that runs real programs.

I started with the Nand2Tetris digital-design projects (Projects 1-3) as the foundation, then moved on to RISC-V (Projects 4-9). The end goal is to run the processor on an FPGA.

**Where it stands:** the single-cycle CPU works. Every module passes its testbench, the full CPU passes its end-to-end test (35/35 checks), and five real programs (Fibonacci, array sum/max, multiplication, bubble sort, byte and string operations) run correctly on it. Byte and halfword loads and stores are included, and the CPU's waveforms can be inspected in GTKWave.

## Folders

| Folder | What's in it |
|---|---|
| [`Project1/`](Project1/README.md) | Boolean logic: gates, muxes, demuxes, decoder |
| [`Project2/`](Project2/README.md) | Adders and the ALUs (16-bit Hack ALU and the 32-bit RV32I `Alu32`) |
| [`Project3/`](Project3/README.md) | Flip-flops, registers, RAM, the 32-bit PC and the 32 x 32 register file |
| [`Project4/`](Project4/README.md) | Instruction decoder and immediate generator |
| [`Project5/`](Project5/README.md) | Control unit (main control and ALU control) |
| [`Project6/`](Project6/README.md) | Instruction memory and data memory |
| [`Project7/`](Project7/README.md) | Branch condition and next-PC logic |
| [`Project8/`](Project8/README.md) | The single-cycle CPU (`Rv32iCpu`) |
| [`Project9/`](Project9/README.md) | Running real programs on the CPU |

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
.\run_test.bat Project2 alu32          # RV32I ALU
.\run_test.bat Project3 regfile        # register file
.\run_test.bat Project4 ImmGen         # immediate generator
.\run_test.bat Project5 control_unit   # control unit
.\run_test.bat Project6 data_mem       # data memory
.\run_test.bat Project7 next_pc        # next-PC logic
.\run_test.bat Project8 cpu            # full CPU
.\run_test.bat Project9 programs       # real programs on the CPU
```

The module names for each project are listed in that project's README. The testbenches print `PASS` or `FAIL` for every check and return a non-zero exit code if anything fails, so a good run ends with `ALL TESTS PASSED`.

Current results:

| Test | Result |
|---|---|
| `Project8 cpu` | 35/35 checks passed |
| `Project9 programs` | all five programs pass, 0 mismatches |
| `Project6 data_mem` | 83/83 checks passed |
| `Project5 main_control` / `control_unit` | 319/319 and 48/48 checks passed |

When a program is loaded you will see a warning like `Not enough words in the file for the requested range [0:1023]`. It is harmless: the program is shorter than the 1024-word instruction memory and the rest is filled with NOPs.

## Design notes

- Single-cycle design: each instruction finishes in one clock cycle. Pipelining only comes after this version is fully verified.
- The PC increases by 4 because RV32I is byte-addressed and instructions are 4 bytes.
- Data memory is byte-addressable and little-endian, with byte, halfword and word access. Halfword and word accesses must be aligned.
- Branches use a separate `PC + immediate` adder, because the ALU is busy comparing the two registers.
- SUB reuses the ALU's adder (`a + ~b + 1`), which is why the adder has a carry-in.
- Every module has a self-checking testbench, and the CPU is checked against a software RV32I model.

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
| Memory map and basic I/O | To do |
| FPGA implementation | To do |
| UART | To do |
| 5-stage pipeline | Optional |

## License

No license has been specified yet.
