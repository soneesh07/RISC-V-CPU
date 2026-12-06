# Project 6: Memory System

The instruction memory and data memory for the CPU. Both are plain Verilog with no dependencies on the other projects.

| Module | File | Purpose |
|---|---|---|
| `InstrMem` | `src/instr_mem.v` | Read-only instruction memory: byte address (the PC) in, 32-bit instruction out |
| `DataMem` | `src/data_mem.v` | Byte-addressable, little-endian data memory for LW and SW |

## InstrMem

```text
InstrMem #(WORDS = 1024, ADDR_BITS = 10, INIT_FILE = "")(addr[31:0]) -> instr[31:0]
```

- 1024 words (4 KB), combinational read. `addr[1:0]` are ignored because instructions are 4-byte aligned.
- `INIT_FILE` is a hex file with one 32-bit word per line, loaded with `$readmemh`. This is how a program gets into the CPU.
- Words that were never loaded, and addresses out of range, read as a NOP (`addi x0, x0, 0` = `0x00000013`).

## DataMem

```text
DataMem #(DEPTH = 4096, ADDR_BITS = 12)(clk, mem_read, mem_write, addr[31:0], write_data[31:0]) -> read_data[31:0]
```

- 4096 bytes, byte-addressable, little-endian (byte 0 of a word is bits [7:0]).
- Write is synchronous: on the rising edge with `mem_write = 1`, the 32-bit word at `addr` is stored (SW).
- Read is combinational: `read_data` is the word at `addr` when `mem_read = 1` and 0 when `mem_read = 0` (LW).
- `addr[1:0]` are ignored for now, so only word-aligned LW and SW work. Addresses wrap at 4096 bytes.
- Still to do: LB, LH, LBU, LHU, SB, SH.

## Testing (`tb/`)

| Testbench | What it checks |
|---|---|
| `instr_mem_tb.v` | One instance loaded by hand and one loaded from `tb/test_prog.hex`: reads at word addresses, unaligned low bits ignored, unwritten word is a NOP, last word, out-of-range is a NOP |
| `data_mem_tb.v` | Memory starts at 0, SW then LW, little-endian byte layout (individual bytes checked), neighbouring words untouched, overwrite, `mem_write = 0` writes nothing even with a clock edge, `mem_read = 0` returns 0, low address bits ignored |

Each testbench prints `PASS` or `FAIL` per check and a summary line.

## Running the tests

From the repository root in PowerShell (`instr_mem` loads `Project6/tb/test_prog.hex`, so run it from the root):

```powershell
.\run_test.bat Project6 instr_mem
.\run_test.bat Project6 data_mem
```
