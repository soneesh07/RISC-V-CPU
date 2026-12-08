# 06_memory_system: Memory System

## What happens here

The CPU has two separate memories. Each cycle the PC addresses the instruction memory, which returns the next instruction. Loads and stores use the data memory, which can access one byte, two bytes or four. On a load, the selected bytes are extended to 32 bits; on a store, only the addressed bytes change.

## Details

The instruction memory and data memory for the CPU. Both are plain Verilog with no dependencies on the other projects.

| Module | File | Purpose |
|---|---|---|
| `InstrMem` | `src/instr_mem.v` | Read-only instruction memory: byte address (the PC) in, 32-bit instruction out |
| `DataMem` | `src/data_mem.v` | Byte-addressable, little-endian data memory for LB LH LW LBU LHU SB SH SW |

## InstrMem

```text
InstrMem #(WORDS = 1024, ADDR_BITS = 10, INIT_FILE = "")(addr[31:0]) -> instr[31:0]
```

- 1024 words (4 KB), combinational read. `addr[1:0]` are ignored because instructions are 4-byte aligned.
- `INIT_FILE` is an optional hex file with one 32-bit word per line, loaded with `$readmemh`. The testbenches in this repository do not use it: they write the program words straight into `imem.mem`.
- Words that were never loaded, and addresses out of range, read as a NOP (`addi x0, x0, 0` = `0x00000013`).

## DataMem

```text
DataMem #(DEPTH = 4096, ADDR_BITS = 12)(clk, mem_read, mem_write, funct3[2:0], addr[31:0], write_data[31:0]) -> read_data[31:0]
```

- 4096 bytes, byte-addressable, little-endian (byte 0 of a word is bits [7:0]).
- `funct3` is the access size, taken straight from the instruction: `000` byte, `001` halfword, `010` word, `100` byte unsigned, `101` halfword unsigned.
- Write is synchronous: on the rising edge with `mem_write = 1`, only the bytes the store covers change (SB one byte, SH two, SW four). The store data is copied into every byte lane it could land in, and a 4-bit byte enable picks the lanes to write, so every other byte keeps its value.
- Read is combinational and 0 when `mem_read = 0`. The aligned word is read, the wanted byte or halfword is picked with `addr[1:0]`, then it is extended to 32 bits: sign-extended for LB and LH, zero-extended for LBU and LHU, unchanged for LW.
- Only aligned accesses are supported. For a halfword access `addr[0]` is ignored and for a word access `addr[1:0]` are ignored, so a misaligned access uses the aligned address below it (the CPU does not raise an exception). Addresses wrap at 4096 bytes.
- A `funct3` that is not valid for the access reads 0 (loads) or writes nothing (stores). In the CPU this never happens, because `MainControl` already turns such instructions into NOPs.

## Testing (`tb/`)

| Testbench | What it checks |
|---|---|
| `instr_mem_tb.v` | An instance loaded by hand: reads at word addresses, unaligned low bits ignored, unwritten word is a NOP, last word, out-of-range is a NOP |
| `data_mem_tb.v` (83 checks) | Word access: memory starts at 0, SW then LW, little-endian layout, neighbours untouched, overwrite, `mem_write = 0` and `mem_read = 0`. Byte and halfword access: LB/LBU on all four lanes and LH/LHU on both halves with sign and zero extension (patterns `0x80FF7F01` and `0x80017FFF`), SB on each lane and SH on each half storing only the low 8 / 16 bits with the neighbouring bytes and words untouched, misaligned LH LHU LW SH SW, `mem_read = 0` for all 8 `funct3` values, `mem_write = 0` for all 8, and invalid `funct3` (loads return 0, stores write nothing). I checked that the test fails when I deliberately break the memory (11 different bugs were all caught) |

Each testbench prints `PASS` or `FAIL` per check and a summary line.

## Running the tests

From the repository root in PowerShell:

```powershell
.\run_test.bat 06_memory_system instr_mem
.\run_test.bat 06_memory_system data_mem
```
