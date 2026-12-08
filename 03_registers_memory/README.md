# 03_registers_memory: Sequential Logic and Memory

## What happens here

Gates alone cannot remember anything. A flip-flop stores one bit on a clock edge, and grouping bits gives registers and RAM. The CPU needs two things from this part: the `PC`, which holds the address of the current instruction, and the `Regfile`, which reads two source registers and writes one destination register.

## Details

Storage, from a single flip-flop up to a 512-word RAM (Nand2Tetris Project 3). On top of that I built the 32-bit parts the RV32I CPU needs: `Reg32`, the `PC`, and the 32 x 32 register file `Regfile`.

```text
Dff -> Bit -> Reg -> Ram8 -> Ram64 -> Ram512
                |
                `-> Reg32 -> Regfile (32 registers)
                          `-> PC
```

## Modules (`src/`)

| Module | Function |
|---|---|
| `Dff` | 1-bit data flip-flop |
| `Bit` | 1-bit storage with a load control |
| `Reg` | 16-bit register |
| `Ram8`, `Ram64`, `Ram512` | 8 to 512 words of 16 bits, each built from the smaller one |
| `Reg32` | 32-bit register with load enable (two 16-bit `Reg`) |
| `PC` | 32-bit program counter: reset, load, increment by 4, hold |
| `Regfile` | 32 registers x 32 bits, 2 read ports, 1 write port, x0 always 0 |

The 16-bit RAMs are there as a reference for memory design; the largest is `Ram512`. The CPU's own memories are separate and byte-addressable (06_memory_system).

## PC

```text
PC(in[31:0], ld, inc, rst, clk) -> out[31:0]
```

Priority is reset, then load, then increment, then hold. On the rising clock edge:

| `rst` | `ld` | `inc` | Next PC |
|---|---|---|---|
| 1 | x | x | 0 |
| 0 | 1 | x | `in` |
| 0 | 0 | 1 | `out + 4` |
| 0 | 0 | 0 | `out` |

It increments by 4 because RV32I is byte-addressed and every instruction is 4 bytes. In the CPU (08_cpu_single_cycle) I keep `ld = 1` and `inc = 0` and feed it the next PC computed by the branch logic from 07_branch_nextpc.

## Regfile

```text
Regfile(clk, reg_write, rs1[4:0], rs2[4:0], rd[4:0], write_data[31:0])
    -> read_data1[31:0], read_data2[31:0]
```

- **Write:** on the rising edge with `reg_write = 1`, register `rd` takes `write_data`. A two-level decoder picks the register: `rd[4:3]` selects one of four groups of eight, then `rd[2:0]` selects one inside the group.
- **Read:** two independent combinational read ports built from `Mux8way32` trees (low three bits select inside a group, top two bits select the group).
- **x0:** register 0 always loads the constant 0, so writes to it do nothing and reads return 0.

## Testing (`tb/`)

| Testbench | What it checks |
|---|---|
| `dff_tb.v`, `bit_tb.v`, `reg_tb.v` | Load, hold and clock-edge behavior |
| `ram8_tb.v`, `ram64_tb.v`, `ram512_tb.v` | Reading and writing at each RAM level |
| `reg32_tb.v` | 10 cases: load 0, load all ones, hold when `ld = 0`, input changing just before and after the clock edge, different upper and lower halves, rapid input changes while holding |
| `pc_tb.v` | 20 cases: reset, reset beating load and increment, load, load beating increment, increment by 4, hold, input changes around the clock edge, overflow wraparound |
| `regfile_tb.v` | 20 cases: x0 reads 0, writes to x1, x8, x15, x16, x23 and x31, overwrite, `reg_write = 0` holds the value, writes to x0 ignored, all-zero and all-one data, reading two registers at once, changing read addresses without writing |

## Running the tests

From the repository root in PowerShell:

```powershell
.\run_test.bat 03_registers_memory reg32
.\run_test.bat 03_registers_memory pc
.\run_test.bat 03_registers_memory regfile
.\run_test.bat 03_registers_memory dff
.\run_test.bat 03_registers_memory bit
.\run_test.bat 03_registers_memory reg
.\run_test.bat 03_registers_memory ram8
.\run_test.bat 03_registers_memory ram64
.\run_test.bat 03_registers_memory ram512
```
