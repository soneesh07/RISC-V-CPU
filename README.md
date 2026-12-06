# 32-bit RISC-V CPU

A 32-bit RISC-V processor design project using Verilog HDL, focused on digital logic, datapath design, instruction decoding, and processor verification.

## Overview

This project aims to develop a 32-bit RISC-V CPU from foundational digital logic and arithmetic components to a functioning processor. It builds on concepts explored through Nand2Tetris while targeting the RISC-V instruction set architecture (ISA).

**Status:** In development. The 32-bit datapath building blocks (Mux32, Add32, Reg32, PC, ALU32, Register File), the instruction decoder, the immediate generator and the control unit are implemented and pass their testbenches. The memories (`Project6/`) are done and tested; branch/next-PC logic (`Project7/`) is done and tested. The single-cycle CPU (`Project8/`) and real-program tests (`Project9/`) are written; run `Project8 cpu` and `Project9 programs` to confirm.

### Progress

| Roadmap part | Status |
|---|---|
| Nand2Tetris Projects 1-3 (foundation) | Done |
| 32-bit datapath: Mux32, Add32, Reg32, PC (PC + 4) | Done, tested |
| ALU32 (ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU + zero flag) | Done, tested |
| Register file (32 x 32, 2 read / 1 write, x0 = 0) | Done, tested |
| Instruction decoder and immediate generator (`Project4/`) | Done, tested (checked against real assembled instructions) |
| Control unit: main control and ALU control (`Project5/`) | Done, tested (checked against real assembled instructions) |
| Memories: instruction memory + data memory, LW/SW (`Project6/`) | Done, tested |
| Branch condition and next-PC logic (`Project7/`) | Done, tested |
| Single-cycle CPU integration (`Project8/`) | Done, tested |
| Assembler flow and real programs (`Project9/`) | Done, tested |
| FPGA | Not started |

## Repository Contents

The public repository currently contains:

- `Project1/` — Foundational combinational logic components.
- `Project2/` — Arithmetic and ALU-related components.
- `Project3/` — Sequential logic and memory-related components.
- `Project4/` — RV32I instruction decoder and immediate generator.
- `Project5/` — RV32I control unit (main control and ALU control).
- `Project6/` — Instruction memory and byte-addressable data memory.
- `Project7/` — Branch condition and next-PC logic.
- `Project8/` — RV32I single-cycle CPU and end-to-end program test.
- `Project9/` — Assembler, reference simulator and four real programs that run on the CPU.
- `run_test.bat` — Windows batch script for running tests.
- `.gitignore` — Git ignore configuration.

Additional 32-bit CPU components developed locally have not yet been uploaded and reviewed as part of the public repository.

## Development Goals

- Develop and verify 32-bit datapath components.
- Implement the ALU, register file, program counter, and immediate-generation logic.
- Design instruction decoding and control logic for the intended RISC-V instruction subset.
- Integrate the datapath, control unit, and memory interfaces.
- Test individual modules and instruction execution through simulation.
- Explore synthesis and FPGA implementation where practical.

## Planned Workflow

1. Review the existing Verilog modules and testbenches.
2. Validate and improve the test-running workflow.
3. Reconcile locally developed CPU components with the public repository.
4. Define and document the supported RISC-V instructions.
5. Integrate the processor and verify its behavior.
6. Document simulation results and hardware implementation, if completed.

## Tools and Technologies

- **HDL:** Verilog first; SystemVerilog only where plain Verilog is not practical (currently only `$fatal` in testbenches so a failing test returns a non-zero exit code)
- **Simulation:** Icarus Verilog
- **Waveform analysis:** GTKWave
- **Version control:** Git and GitHub

## Running tests

On Windows (PowerShell): `.\run_test.bat Project2 alu32`, `.\run_test.bat Project3 pc`, `.\run_test.bat Project4 ImmGen`, `.\run_test.bat Project5 control_unit`, etc. (needs Icarus Verilog on PATH).
The 32-bit testbenches exit with a non-zero code if any check fails.

## Verification

Module-level and processor-level verification will be documented as testing is completed. No instruction support, integration milestone, or simulation result is considered complete without corresponding implementation and verification.

## License

No license has been specified yet.
