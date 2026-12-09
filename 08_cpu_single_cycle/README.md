# 08_cpu_single_cycle: RV32I Single-Cycle CPU

## What happens here

All the earlier parts are wired into one processor. In a single clock cycle it fetches the instruction at the PC, decodes it, reads the registers, computes in the ALU, accesses data memory if needed, and prepares the result. On the clock edge the result is written and the PC moves on. One instruction per cycle means CPI is 1.

## Details

This is where everything comes together. `Rv32iCpu` connects all the earlier parts into a working processor in which every instruction finishes in one clock cycle.

```text
Rv32iCpu #(PROGRAM = "", EXT_BUS = 0) (clk, rst, bus_rdata)
    -> dbg_pc, dbg_instr, dbg_reg_write, dbg_rd, dbg_wb, bus_addr, bus_wdata, bus_funct3, bus_read, bus_write
```

| Port / parameter | Meaning |
|---|---|
| `PROGRAM` | Optional hex file for the instruction memory (one 32-bit word per line, read with `$readmemh`). Empty by default: the testbenches leave it empty and write the program words into the instruction memory themselves. The repository contains no hex files |
| `EXT_BUS` | `0` (default): the CPU uses its own `DataMem`. `1`: data accesses go out on the `bus_*` ports and the read data comes back on `bus_rdata`; the internal `DataMem` is switched off (used by 10_computer_io) |
| `clk` | Clock |
| `rst` | Reset: forces the PC to 0 and blocks register and memory writes while high |
| `dbg_pc`, `dbg_instr` | Current PC and instruction |
| `dbg_reg_write`, `dbg_rd`, `dbg_wb` | The register write being committed this cycle (used by the testbenches) |
| `bus_addr`, `bus_wdata`, `bus_funct3`, `bus_read`, `bus_write` | The data access of this cycle (always driven) |
| `bus_rdata` | Read data from outside, used only when `EXT_BUS = 1` |

## Datapath

![Single-cycle RV32I datapath: PC, InstrMem, decoder and control, Regfile, ALU, DataMem, write-back and the next-PC loop](docs/single_cycle_datapath.png)

Vector version: [`docs/single_cycle_datapath.svg`](docs/single_cycle_datapath.svg). The same flow as text:

```text
PC -> InstrMem -> InstrDecoder -> ControlUnit -> control signals
                       |             ImmGen
                       v
                   Regfile (rs1, rs2) -> ALU -> DataMem -> write-back -> Regfile (rd)
                                          |
                          BranchCond + NextPc -> next PC -> PC
```

| Stage | Modules | From |
|---|---|---|
| Fetch | `PC` (loaded with the next PC every cycle, reset to 0), `InstrMem` | 03_registers_memory, 06_memory_system |
| Decode | `InstrDecoder`, `ImmGen`, `ControlUnit` | 04_decoder_immgen, 05_control_unit |
| Registers | `Regfile` | 03_registers_memory |
| Execute | `Alu32` | 02_alu |
| Memory | `DataMem` (LB LH LW LBU LHU SB SH SW) | 06_memory_system |
| Next PC | `BranchCond`, `NextPc` | 07_branch_nextpc |

The selectors:

- ALU input A (`alu_src_a`): `00` rs1, `01` PC (for AUIPC), `10` constant 0 (for LUI).
- ALU input B (`alu_src_b`): `0` rs2, `1` immediate.
- Write-back (`result_src`): `00` ALU result, `01` memory data (loads), `10` PC + 4 (JAL and JALR).
- Load / store size: `funct3` from the decoder goes straight to `DataMem`. `ControlUnit` makes a load or store with an invalid `funct3` a NOP.
- Next PC: `PC + 4`, or `PC + immediate` (taken branch, JAL), or `(rs1 + imm) & ~1` (JALR).

## Supported instructions

ADD SUB AND OR XOR SLL SRL SRA SLT SLTU, ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI, LB LH LW LBU LHU, SB SH SW, BEQ BNE BLT BGE BLTU BGEU, JAL JALR, LUI AUIPC.

Not supported: FENCE, ECALL, EBREAK, CSR and the M/A/F/D extensions. An unknown opcode, or a load or store with a `funct3` that RV32I does not have (such as LD, LWU, SD), runs as a NOP. Halfword and word accesses must be aligned: a misaligned one uses the aligned address below it.

## Testing

`tb/cpu_tb.v` runs a test program that is embedded in the testbench (machine code, with the assembly in the comments). The program uses every kind of supported instruction except the byte and halfword loads and stores (those are tested by `06_memory_system/tb/data_mem_tb.v` and by the `byte_ops` program in 09_test_programs): R-type and I-type ALU operations, shifts, SLT and SLTU, LUI, AUIPC, SW and LW, taken and not-taken branches of all six kinds (forward and backward), a small loop, JAL, JALR (including a target with bit 0 set) and a write to x0.

The testbench records every register write the CPU commits in a shadow register file. At the end it compares:

- all 32 registers,
- the two stored words in data memory (`mem[0x100]` and `mem[0x104]`),
- the final PC (the program ends in a `jal x0, Lend` loop),

against expected values from an external RV32I reference (not in this repository).

Result: `Rv32iCpu Test: 35/35 PASSED` (32 registers, 2 memory words and the final PC).

## Running the test

From the repository root in PowerShell:

```powershell
.\run_test.bat 08_cpu_single_cycle cpu
```

A good run ends with `ALL TESTS PASSED`.

## Waveforms (GTKWave)

`tb/cpu_tb.v` also writes a waveform file while it runs:

```verilog
$dumpfile("08_cpu_single_cycle/sim/cpu.vcd");
$dumpvars(2, Rv32iCpu_tb);
```

Depth 2 dumps the testbench and the CPU's own top-level wires (24 KB). Depth 0 also dumps every gate inside the register file and gives a 10 MB file. A VCD cannot hold an array, so the testbench names every register of the register file (`x0` ... `x31`) as its own wire.

Registers have no reset value, so they show `X` until the first write to them. That is harmless for the tests.

### Opening the waves

Run the test first (it creates `08_cpu_single_cycle/sim/cpu.vcd`), then from the repository root:

```powershell
gtkwave 08_cpu_single_cycle/waves/cpu.gtkw
```

`waves/cpu.gtkw` is a ready-made view: fetch, branch/jump control, write-back, ALU, data memory and x1..x31. The instruction signal is shown as assembly text, for example `jal x22, Lj`, using the translate filter `waves/test_prog_filter.txt` (it maps each instruction word of the test program to its assembly text). To rebuild the view from scratch use the Tcl script instead:

```powershell
gtkwave 08_cpu_single_cycle/sim/cpu.vcd --script 08_cpu_single_cycle/waves/cpu_view.tcl
```

Cycle n's instruction is on screen from `25 + 10n` ns to `35 + 10n` ns, and its register write happens at the rising edge at the end of that cycle.

### What the pictures show

| Screenshot | What to look at |
|---|---|
| `waves/cpu_pc_and_reg_writes.png` (25-135 ns) | `pc` steps by 4, `rd` and `wb_data` show each result being written, and `x1`..`x10` change one clock edge later. `zero` is high for `and x5, x1, x2` (result 0). |
| `waves/cpu_taken_branch.png` (225-325 ns) | `branch` is high for every branch, `branch_taken` only for the six taken ones, and `next_pc` jumps ahead (0x54 -> 0x5C) when it is. `beq x1, x2, Lx` is not taken, so `pc` continues to 0x88. |
| `waves/cpu_jal_jalr.png` (325-425 ns) | `jal x22, Lj` writes the link address 0x98 (`pc + 4`). `jalr x28, 0, x27` has ALU result 0xBD but `next_pc` is 0xBC: bit 0 is cleared. |

Register writes (`pc` stepping by 4, results written back):

![GTKWave: pc and register writes, 25-135 ns](waves/cpu_pc_and_reg_writes.png)

Taken and not-taken branches (`branch`, `branch_taken`, `next_pc`):

![GTKWave: taken branches, 225-325 ns](waves/cpu_taken_branch.png)

JAL and JALR (link address, and bit 0 cleared in the JALR target):

![GTKWave: JAL and JALR, 325-425 ns](waves/cpu_jal_jalr.png)

The title bar in these screenshots shows `Project8`, the folder's old name.

### Things noticed in the waves

- `rst` used to force only the PC to 0, so instruction 0 was executed again during a reset and could write a register or memory. `reg_write` and `mem_write` are now gated with `~rst` inside the CPU (this also covers `dbg_reg_write` and `bus_write`). `run_test.bat 08_cpu_single_cycle cpu_reset` resets in the middle of a run and checks that nothing is written. (`IoRegs` in 10_computer_io also ignores writes while `rst` is high.)
