# Project 6: Memory System

| Module | File | Purpose |
|---|---|---|
| `InstrMem` | `src/instr_mem.v` | Read-only instruction memory, `addr` (PC) in, 32-bit instruction out. Optional `INIT_FILE` hex program. Unloaded/out-of-range reads give NOP (`addi x0,x0,0`) |
| `DataMem` | `src/data_mem.v` | Byte-addressable, little-endian data memory. Synchronous write (`mem_write`), combinational read (`mem_read`, 0 when off). LW/SW only; `addr[1:0]` ignored for now |

Byte/halfword access (LB, LH, SB, SH) is planned for a later step.

```text
.\run_test.bat Project6 instr_mem
.\run_test.bat Project6 data_mem
```
Run from the repo root (`instr_mem` loads `Project6/tb/test_prog.hex`).
