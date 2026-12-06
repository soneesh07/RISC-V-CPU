# Project 3: Sequential Logic and Memory

Storage elements, from a single flip-flop up to RAMs (Nand2Tetris Project 3), plus the **32-bit parts the RV32I CPU actually uses: `Reg32`, `PC` and the 32 x 32 `Regfile`**.

| | |
|---|---|
| **Roadmap part** | Part 3 (32-bit datapath: Reg32, PC32) and Part 5 (register file) |
| **Depends on** | Project 1 (gates, muxes, `Decoder`, `Mux8way32`), Project 2 (`Add32` in the PC) |
| **Used by** | Project 8 (`PC` and `Regfile` in the CPU) |

## Modules (`src/`)

### 32-bit modules used by the CPU

| Module | File | Function |
|---|---|---|
| `Reg32` | `reg32.v` | 32-bit register with load enable (two `Reg` of 16 bits) |
| `PC` | `pc.v` | 32-bit program counter: reset, load, increment by **4**, hold |
| `Regfile` | `regfile.v` | 32 registers x 32 bits, 2 read ports, 1 write port, **x0 always 0** |

### Foundation modules (Nand2Tetris, 16-bit)

| Module | File | Function |
|---|---|---|
| `Dff` | `dff.v` | 1-bit data flip-flop |
| `Bit` | `bit.v` | 1-bit storage with load control |
| `Reg` | `reg.v` | 16-bit register |
| `Ram8`, `Ram64`, `Ram512`, `Ram4k`, `Ram16k` | `ram*.v` | 8 to 16384 words x 16 bits, built hierarchically |

The 16-bit RAMs are kept as references for memory design. The CPU's memories are written separately in Project 6 (byte-addressable). `ram16k` is intentionally excluded from the test runner (see below).

```text
Dff -> Bit -> Reg -> Ram8 -> Ram64 -> Ram512 -> Ram4k -> Ram16k
                |
                `-> Reg32 -> Regfile (x32)
                          `-> PC
```

## PC

```text
PC(in[31:0], ld, inc, rst, clk) -> out[31:0]
```

Priority: **reset > load > increment > hold**. On the rising clock edge:

| `rst` | `ld` | `inc` | Next PC |
|---|---|---|---|
| 1 | x | x | `0` |
| 0 | 1 | x | `in` |
| 0 | 0 | 1 | `out + 4` |
| 0 | 0 | 0 | `out` (hold) |

The increment is 4, not 1, because RV32I is byte-addressed and instructions are 4 bytes. In the CPU (Project 8), `ld = 1` and `inc = 0` every cycle, and `in` is the `next_pc` chosen by `NextPc` (Project 7).

## Regfile

```text
Regfile(clk, reg_write, rs1[4:0], rs2[4:0], rd[4:0], write_data[31:0])
    -> read_data1[31:0], read_data2[31:0]
```

- **Write:** on the rising edge when `reg_write = 1`, register `rd` loads `write_data`. Write selection uses a two-level decoder: `rd[4:3]` picks one of four groups of eight, then `rd[2:0]` picks the register.
- **Read:** two independent combinational read ports built from `Mux8way32` trees (`rs1[2:0]` / `rs2[2:0]` inside a group, `rs1[4:3]` / `rs2[4:3]` across groups).
- **x0:** register 0 is a `Reg32` that always loads constant 0, so writes to x0 have no effect and reads of x0 return 0.

## RAM16K (foundation)

16,384 words x 16 bits, 14-bit address. The upper two address bits select one of four `Ram4k` blocks through `Dmux4way` / `Mux4way16`:

```text
address[13:12] -> Dmux4way -> 4 x Ram4k -> Mux4way16 -> out
```

It was verified with the official Nand2Tetris Hardware Simulator (supplied test script and compare file matched).

## Verification (`tb/`)

| Testbench | Covers |
|---|---|
| `dff_tb.v`, `bit_tb.v`, `reg_tb.v` | Load, hold and edge behavior of the 1-bit and 16-bit storage |
| `ram8_tb.v` ... `ram4k_tb.v`, `ram16k_tb.v` | Read/write of every RAM level |
| `reg32_tb.v` | 10 cases: load 0, load all ones, hold when `ld = 0`, input changes just before/after the clock edge, different upper/lower 16-bit patterns, rapid input changes while holding |
| `pc_tb.v` | 20 cases: reset, reset priority over load/increment/both, load, load priority over increment, increment by 4, hold, input changes around the clock edge, overflow wraparound |
| `regfile_tb.v` | 20 cases: x0 reads 0, writes to x1, x8, x15, x16, x23, x31, overwrite, `reg_write = 0` holds, writes to x0 ignored, all-zero and all-ones data, simultaneous reads of two registers, read address changes without writes |

## Running the tests

From the repository root (PowerShell):

```powershell
.\run_test.bat Project3 reg32
.\run_test.bat Project3 pc
.\run_test.bat Project3 regfile
.\run_test.bat Project3 dff
.\run_test.bat Project3 bit
.\run_test.bat Project3 reg
.\run_test.bat Project3 ram8
.\run_test.bat Project3 ram64
.\run_test.bat Project3 ram512
.\run_test.bat Project3 ram4k
```

`ram16k` is intentionally excluded from the runner (the legacy 16-bit RAM simulation is not needed for the RV32I CPU); running it prints a message and exits with code 2. The runner compiles only the modules each test needs. Output goes to `Project3/sim/` (ignored by Git).
