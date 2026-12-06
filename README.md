# 32-bit RISC-V CPU (RV32I) in Verilog

A single-cycle 32-bit RISC-V (RV32I subset) processor built from the ground up in Verilog: logic gates, adders, ALU, registers, decoder, control unit, memories, branch logic, a complete CPU, an assembler, and real programs running on it.

The project starts from the Nand2Tetris digital-design foundation (Projects 1-3) and then moves to RISC-V (Projects 4-9). The end goal is a verified processor running on an FPGA.

**Status (2026-12-06):** The single-cycle CPU is complete. All unit testbenches pass, the CPU passes its end-to-end test (35/35 checks), and four real programs (Fibonacci, array sum/max, multiplication, bubble sort) run correctly on the RTL (0 mismatches).

---

## Repository map

| Folder | Topic | Roadmap part | Status |
|---|---|---|---|
| [`Project1/`](Project1/README.md) | Boolean logic: gates, muxes, demuxes, 16/32-bit variants | Foundation | Done, tested |
| [`Project2/`](Project2/README.md) | Arithmetic: adders, Hack ALU, **Add32 / Alu32 (RV32I ALU)** | Parts 3-4 | Done, tested |
| [`Project3/`](Project3/README.md) | Sequential: DFF, registers, RAMs, **Reg32, PC (+4), 32x32 Register File** | Parts 3, 5 | Done, tested |
| [`Project4/`](Project4/README.md) | Instruction decoder and immediate generator | Part 6 | Done, tested |
| [`Project5/`](Project5/README.md) | Control unit (main control + ALU control) | Part 7 | Done, tested |
| [`Project6/`](Project6/README.md) | Instruction memory and byte-addressable data memory (LW/SW) | Part 8 | Done, tested |
| [`Project7/`](Project7/README.md) | Branch condition and next-PC logic | Part 9 | Done, tested |
| [`Project8/`](Project8/README.md) | Single-cycle CPU integration (`Rv32iCpu`) | Part 10-11 | Done, tested |
| [`Project9/`](Project9/README.md) | Assembler, reference simulator, real programs | Part 12 | Done, tested |

Each folder has its own README with the modules, interfaces, how to run the tests, and what the tests cover.

## Architecture

```text
                +-----------------------------------------------------------+
                |                         Rv32iCpu (Project8)               |
                |                                                           |
   +-------+    |  +---------+   +--------------+   +-----------+           |
   |  PC   |----|->| InstrMem|-->| InstrDecoder |-->| ControlUnit|--signals-+--+
   |(Proj3)|    |  | (Proj6) |   |   (Proj4)    |   |  (Proj5)  |           |  |
   +---^---+    |  +---------+   +------+-------+   +-----------+           |  |
       |        |                       |  ImmGen (Proj4)                   |  |
       |        |                +------v-------+                           |  |
       |        |                |   Regfile    |--rs1/rs2-->  ALU32 (Proj2)|  |
       |        |                |   (Proj3)    |<--wb-----+      |         |  |
       |        |                +--------------+          |   DataMem      |  |
       |        |                                          +---(Proj6)      |  |
   +---+--------+--+                                                        |  |
   | NextPc +      |<-- BranchCond (Proj7) <-- ALU zero / alu_out[0] --------+  |
   | BranchCond    |                                                           |
   +---------------+-----------------------------------------------------------+
```

Next PC: `PC + 4`, or `PC + imm` (taken branch, JAL), or `(rs1 + imm) & ~1` (JALR).

## Supported instructions

| Group | Instructions |
|---|---|
| R-type ALU | ADD SUB AND OR XOR SLL SRL SRA SLT SLTU |
| I-type ALU | ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI |
| Loads / stores | LW SW |
| Branches | BEQ BNE BLT BGE BLTU BGEU |
| Jumps | JAL JALR |
| Upper immediates | LUI AUIPC |

**Not supported yet:** LB LH LBU LHU SB SH, FENCE, ECALL, EBREAK, CSR instructions, and the M/A/F/D extensions. Unknown opcodes behave as a NOP.

## Running the tests

Requirements: [Icarus Verilog](https://steveicarus.github.io/iverilog/) (`iverilog`, `vvp`) on PATH, and Python 3 for the Project9 tools. The runner is a Windows batch file; run it from the **repository root** in PowerShell:

```powershell
.\run_test.bat ProjectN MODULE
```

Examples:

```powershell
.\run_test.bat Project2 alu32          # RV32I ALU
.\run_test.bat Project3 regfile        # 32 x 32 register file
.\run_test.bat Project4 ImmGen         # immediate generator
.\run_test.bat Project5 control_unit   # control unit
.\run_test.bat Project6 data_mem       # data memory
.\run_test.bat Project7 next_pc        # next-PC logic
.\run_test.bat Project8 cpu            # full single-cycle CPU
.\run_test.bat Project9 programs       # four real programs on the CPU
```

The module names accepted for each project are listed in that project's README. The 32-bit testbenches print `PASS` / `FAIL` per check and exit with a non-zero code if anything fails; a passing run ends with `ALL TESTS PASSED`.

### Current results

| Test | Result |
|---|---|
| `Project8 cpu` | 35/35 checks passed (32 registers, 2 stored words, final PC) |
| `Project9 programs` | `fib`, `sum_array`, `mul`, `bubble_sort`: 0 mismatches |

Other project testbenches (Projects 4-7) are documented in their READMEs with check counts.

A harmless warning appears when programs are loaded: `$readmemh ... Not enough words in the file for the requested range [0:1023]`. The program files are shorter than the 1024-word instruction memory; the rest is filled with NOPs.

## Quick demo: assemble and run a program

```powershell
python Project9/tools/rvasm.py Project9/programs/fib.s -o Project9/programs/fib.hex -l Project9/programs/fib.lst
python Project9/tools/rvsim.py Project9/programs/fib.hex     # reference simulator
.\run_test.bat Project9 programs                             # same programs on the Verilog CPU
```

## Tools

- **HDL:** Verilog (SystemVerilog only for `$fatal` in testbenches, so failing tests return a non-zero exit code)
- **Simulation:** Icarus Verilog
- **Waveforms:** GTKWave (CPU waveform analysis still to do)
- **Scripting:** Python 3 (assembler and reference simulator)
- **Version control:** Git and GitHub

## Roadmap

| Part | Status |
|---|---|
| Nand2Tetris Projects 1-3 (foundation) | Done |
| RV32I ISA study | Done |
| 32-bit datapath, ALU32, register file | Done, tested |
| Decoder, ImmGen, control unit | Done, tested |
| Instruction/data memory (LW/SW) | Done, tested |
| Branch / jump / next-PC | Done, tested |
| Single-cycle CPU | Done, tested |
| Real programs and assembler | Done, tested |
| GTKWave waveform analysis of the CPU | To do |
| Byte/halfword loads and stores (LB LH LBU LHU SB SH) | To do |
| Complete computer: memory map and basic I/O | To do |
| FPGA implementation | To do |
| UART / peripherals | To do |
| 5-stage pipeline (optional) | Optional |

## Design notes

- Single-cycle design: every instruction completes in one clock cycle. Pipelining comes only after the single-cycle CPU is fully verified.
- The PC increments by 4 (RV32I is byte-addressed; instructions are 4 bytes).
- Data memory is byte-addressable and little-endian. Only word access (LW/SW) is implemented so far; low address bits are ignored.
- Branches use a separate PC + immediate adder because the ALU is busy comparing the operands.
- SUB reuses the ALU adder (`a + ~b + 1`), and `Add32c` provides the carry-in needed for that.
- Verification is mandatory: every module has a self-checking testbench, and the CPU is checked against a software RV32I reference model.

## License

No license has been specified yet.
