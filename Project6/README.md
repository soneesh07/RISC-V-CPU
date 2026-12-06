# Project 6: Memory System

Instruction memory and data memory for the RV32I CPU.

| | |
|---|---|
| **Roadmap part** | Part 8 (memory system) |
| **Depends on** | Nothing (self-contained, plain Verilog) |
| **Used by** | Project 8 (`InstrMem` and `DataMem` in the CPU) |
| **Test modules** | `instr_mem`, `data_mem` |

## Modules (`src/`)

| Module | File | Purpose |
|---|---|---|
| `InstrMem` | `instr_mem.v` | Read-only instruction memory. Byte address (the PC) in, 32-bit instruction out |
| `DataMem` | `data_mem.v` | Byte-addressable, little-endian data memory for LW / SW |

### InstrMem

```text
InstrMem #(WORDS = 1024, ADDR_BITS = 10, INIT_FILE = "")(addr[31:0]) -> instr[31:0]
```

- 1024 words (4 KB). Combinational read; `addr[1:0]` are ignored (instructions are 4-byte aligned).
- `INIT_FILE`: hex file with one 32-bit word per line, loaded with `$readmemh` (this is how the assembler output from Project 9 gets into the CPU).
- Unloaded words and out-of-range addresses read as **NOP** (`addi x0, x0, 0` = `0x00000013`).

### DataMem

```text
DataMem #(DEPTH = 4096, ADDR_BITS = 12)(clk, mem_read, mem_write, addr[31:0], write_data[31:0]) -> read_data[31:0]
```

- 4096 bytes, **byte-addressable, little-endian** (byte 0 of a word is bits [7:0]).
- **Write** is synchronous: on the rising edge when `mem_write = 1`, the 32-bit word at `addr` is stored (SW).
- **Read** is combinational: `read_data` is the 32-bit word at `addr` when `mem_read = 1`, and `0` when `mem_read = 0` (LW).
- `addr[1:0]` are ignored for now: only word-aligned LW / SW are supported. Addresses wrap at `DEPTH` bytes.
- Not implemented yet: LB, LH, LBU, LHU, SB, SH (planned: byte-enable writes and sign/zero-extending reads).

## Verification (`tb/`)

| Testbench | Covers |
|---|---|
| `instr_mem_tb.v` | Hand-loaded instance and a `$readmemh` instance (`tb/test_prog.hex`): reads at word addresses, unaligned low bits ignored, unwritten word = NOP, last word, out-of-range = NOP |
| `data_mem_tb.v` | Memory starts at 0, SW then LW, little-endian byte layout (checks the individual bytes), neighbouring words untouched, overwrite, `mem_write = 0` does not write even with a clock edge, `mem_read = 0` returns 0, low address bits ignored |

Both testbenches print a `PASS` / `FAIL` line per check and a summary (`... Test: N/N PASSED`).

## Running the tests

From the repository root (PowerShell). `instr_mem` loads `Project6/tb/test_prog.hex`, so it must be run from the root:

```powershell
.\run_test.bat Project6 instr_mem
.\run_test.bat Project6 data_mem
```
