# Project 8: RV32I Single-Cycle CPU

`Rv32iCpu` (`src/rv32i_cpu.v`) connects the earlier parts: `PC`, `InstrMem`, `InstrDecoder`, `ImmGen`, `ControlUnit`, `Regfile`, `Alu32`, `DataMem`, `BranchCond` and `NextPc`.

- `PROGRAM` parameter: hex file loaded into instruction memory
- `rst`: forces PC to 0
- `dbg_*` outputs: PC, instruction and the register write being committed (for testbenches)

## Test

`tb/cpu_tb.v` runs `tb/test_prog.hex` (listing in `tb/test_prog.asm`): every supported instruction type, taken and not-taken branches (forward and backward), JAL, JALR (including an odd target), LUI, AUIPC, SW/LW, and a write to x0. Every committed register write is recorded; the final 32 registers, the two stored words and the final PC are compared with a software RV32I reference model.

```text
.\run_test.bat Project8 cpu
```
Run from the repo root.
