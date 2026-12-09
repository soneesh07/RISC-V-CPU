# 11_cpu_pipeline: 5-stage pipelined RV32I CPU

## What happens here

The single-cycle CPU does all the work of one instruction before starting the next. The pipeline splits that work into five stages, so up to five instructions are in progress at once. This creates hazards: an instruction may need a result that is not written yet (solved by forwarding, or a one-cycle stall after a load), and a taken branch means the instructions fetched behind it must be thrown away (flush).

## Details

`Rv32iPipelineCpu` runs IF -> ID -> EX -> MEM -> WB with four pipeline registers. It is checked in simulation against the single-cycle CPU from `08_cpu_single_cycle`.

## Design

- Forwarding: `src/forwarding_unit.v` forwards EX/MEM (newest) and MEM/WB into EX, including store data. A WB to ID bypass covers a read in the same cycle as the write.
- Load-use stall: `src/hazard_unit.v` (`HazardUnit`): stall when the instruction in EX is a load (`rd != x0`) whose `rd` equals
a register the instruction in ID really reads. LUI, AUIPC and JAL read no registers, and only R, S and B types
read rs2, so there are no false stalls. On a stall PC and IF/ID are held and a bubble (all controls 0) goes into
ID/EX; the load then reaches MEM/WB and forwarding supplies the value, so the penalty is exactly 1 cycle.
A stall cannot coincide with a branch/jump redirect (a stall needs a load in EX).
- Branches and jumps: resolved in EX, predict not-taken. A taken branch, JAL or JALR redirects the PC and flushes IF/ID and ID/EX (2-cycle penalty). Flush wins over stall.
- Reused modules: `PC`, `InstrMem`, `InstrDecoder`, `ImmGen`, `ControlUnit`, `Regfile`, `Alu32`, `BranchCond`, `NextPc`, `DataMem`.

By default data memory is internal. With `EXT_BUS = 1` the data accesses go out on a bus instead, which is how the pipelined computer below is built.

## Diagrams

Datapath ([`docs/pipeline_datapath.svg`](docs/pipeline_datapath.svg)): the five stages, the four pipeline registers, the forwarding paths and the stall, flush and redirect controls.

![5-stage pipeline datapath](docs/pipeline_datapath.png)

Timing of the three hazard cases ([`docs/pipeline_hazards.svg`](docs/pipeline_hazards.svg)): forwarding (no penalty), a load-use stall (1 cycle) and a taken branch (2 cycles).

![Pipeline hazards: forwarding, load-use stall and branch flush](docs/pipeline_hazards.png)

## Tests

Run from the repository root: `.\run_test.bat 11_cpu_pipeline <name>`.

| Name | What it checks |
|---|---|
| `pipeline_basic` | Pipeline registers: a program with spaced dependencies matches the single-cycle CPU |
| `forwarding`, `forwarding_unit` | Dependent instructions and the forwarding unit |
| `hazard`, `hazard_unit` | Load-use cases (6 stall cycles counted exactly) and the hazard unit (exhaustive, 262144 vectors) |
| `branch` | All six branch types, JAL, JALR; 12 flushes and 2 stalls; the wrong path never commits. Also writes `sim/branch.vcd` (waveforms below) |
| `verify` | Six programs against the single-cycle CPU and the reference values |
| `trace` | Cycle-by-cycle diagram of forwarding, a stall and a flush |
| `computer` | The pipelined computer: the four `10_computer_io` programs with the same results (see below) |

## Pipelined computer (memory map and I/O)

`Rv32iPipelineCpu` has the same `EXT_BUS` parameter and `bus_*` ports as the single-cycle CPU. With the default
`EXT_BUS = 0` it uses its own `DataMem`, exactly as before, so the tests above are unchanged. With `EXT_BUS = 1` the
MEM stage drives `bus_addr`, `bus_wdata`, `bus_funct3`, `bus_read` and `bus_write`, `bus_rdata` is the read data coming
back, and the internal `DataMem` is switched off.

`src/pipeline_computer.v` (`Rv32iPipelineComputer`) puts that CPU behind the address decoder, RAM and I/O block of
[`10_computer_io`](../10_computer_io/README.md) (`AddrDecoder` and `IoRegs`, used unchanged, so the memory map is the one
described there). It has the same ports and internal names as `Rv32iComputer`.

```text
                          +--> RAM  (DataMem, 4 KB)
Rv32iPipelineCpu --bus--> AddrDecoder
(EXT_BUS = 1)             +--> I/O block (IoRegs): LED, SWITCH, CONSOLE
                          +--> anything else: unmapped
```

Timing is the only thing that changes. A load or store reaches the bus when it is in the MEM stage, so it happens
after the instruction was fetched, and an I/O store reaches the LED register at the end of that cycle. Only an
instruction that has passed EX can reach the bus, so a wrong-path instruction never touches I/O. A load from `SWITCH`
or the LED register that is followed by a dependent instruction costs the usual one stall cycle.

`tb/computer_tb.v` (`PipelineComputer_tb`) runs the same four programs as `10_computer_io/tb/computer_tb.v`
(`led_count`, `switch_echo`, `hello`, `map_probe`) on four `Rv32iPipelineComputer` instances, with the same expected
values (computed with the external reference, see the 10 README). Per program it checks all 32 registers, the RAM
words, the final LED value, the ordered log of LED and CONSOLE writes, the number of SWITCH reads, and that the CPU's
own `DataMem` stayed unused. Two checks differ from the single-cycle test. The pipeline needs more cycles, so 400 are
simulated instead of 114. And its fetch address in the final `j done` loop cycles through done, done + 4 and done + 8
(the two younger instructions are fetched and flushed each time), so the final-PC check accepts those three addresses.
No CPI is measured for these four programs.

## Verification and CPI

`tb/verify_tb.v` (`Verify_tb`) runs six programs (`test_prog`, `fib`, `sum_array`, `mul`, `bubble_sort`,
`byte_ops`), one after the other, on the single-cycle CPU and on the pipeline side by side (reset, instruction
memory reloaded and data memory cleared between programs). For every program it checks:

1. all 32 registers and all 4096 data-memory bytes: pipeline == single-cycle CPU;
2. final registers and data memory == the expected values typed into `verify_tb.v`, which were computed with an
   external RISC-V reference simulator running the same programs (the pipeline's committed register writes are replayed
   into a shadow register file so registers a program never writes count as 0);
3. the whole sequence of committed register writes (rd, value) == the single-cycle CPU's, so the wrong path never
   commits and nothing is lost;
4. the counts measured in the RTL (instructions, taken branches/jumps = flushes, load-use stalls) == the counts
   counted from the reference's instruction trace, which shares no code with the RTL;
5. pipeline cycles == `I + S + 2T + 4`.

Run: `.\run_test.bat 11_cpu_pipeline verify` (about 20 s). Result: **PASS, all six programs match**.

Cycles are counted from the first cycle after reset until the final `j done` has retired from WB (this includes the
4 cycles of pipeline fill). The final `j done` counts as 1 instruction, as in the single-cycle counts. Its own redirect is not counted as a flush: the program is finished when it retires.
`fib` ends with a backward branch, so its halt address is fetched on the wrong path; the test therefore
detects the end as "`j done` is in EX" (a flushed instruction never reaches EX), not as "halt address fetched".

| Program | Instructions I | Load-use stalls S | Flushes T (taken branches + jumps) | Single-cycle cycles | Single-cycle CPI | Pipeline cycles | Pipeline CPI | (I + S + 2T + 4) / I |
|---|---|---|---|---|---|---|---|---|
| test_prog | 57 | 0 | 13 | 57 | 1.000 | 87 | 1.526 | 1.526 |
| fib | 84 | 0 | 10 | 84 | 1.000 | 108 | 1.286 | 1.286 |
| sum_array | 81 | 8 | 12 | 81 | 1.000 | 117 | 1.444 | 1.444 |
| mul | 110 | 0 | 25 | 110 | 1.000 | 164 | 1.491 | 1.491 |
| bubble_sort | 252 | 28 | 42 | 252 | 1.000 | 368 | 1.460 | 1.460 |
| byte_ops | 381 | 37 | 58 | 381 | 1.000 | 538 | 1.412 | 1.412 |
| **all six** | 965 | 73 | 160 | 965 | 1.000 | 1382 | **1.432** | |

Reading the table: the pipeline needs 1382 cycles where the single-cycle CPU needs 965 (CPI 1.43 instead of 1.00).
The extra 417 cycles are 320 from flushes (160 taken branches/jumps x 2), 73 from load-use stalls and 24 from
pipeline fill (4 per program). Flushes dominate: 16.6% of all executed instructions are taken branches or jumps,
and each costs 2 cycles under the predict-not-taken policy. Forwarding removes every other data hazard, so only
the load-use case stalls. This simulation has no gate delays, so it shows the cycle cost only. The reason to
pipeline is a shorter clock period (each stage does less work per cycle), which is **not measured here**, so
no speedup is claimed.

Mutation check (not part of the test, done once by hand): `verify` was run on deliberately broken copies of the
RTL and failed each time: no flush, flush of IF/ID only, no load-use stall, and no MEM/WB forwarding of `rs1`.
The test is therefore able to catch these bugs.

## Pipeline diagram

Output of `trace` (`.\run_test.bat 11_cpu_pipeline trace`, embedded trace program, self-checking: 1 stall, 1 flush,
the wrong-path instructions at 0x1c and 0x20 never reach WB). This text diagram shows one forwarding, one stall
and one flush (the same events are in the waveform below). Each column is the address of the instruction in that stage and
`----` is a bubble:

```text
cycle   IF    ID    EX    MEM   WB    event
   0   000  ----  ----  ----  ----   
   1   004  000  ----  ----  ----   
   2   008  004  000  ----  ----   
   3   00c  008  004  000  ----   
   4   010  00c  008  004  000   forward EX/MEM -> EX
   5   014  010  00c  008  004   forward EX/MEM -> EX
   6   018  014  010  00c  008   STALL: load-use, hold IF/ID, bubble to EX
   7   018  014  ----  010  00c   
   8   01c  018  014  ----  010   forward MEM/WB -> EX
   9   020  01c  018  014  ----   FLUSH: taken branch/jump in EX, kill IF and ID
  10   024  ----  ----  018  014   
  11   028  024  ----  ----  018   
  12   02c  028  024  ----  ----   
  13   030  02c  028  024  ----   j halt in EX: end of program
PASS: 1 forwarding shown, 1 load-use stall, 1 flush, wrong path (0x1c, 0x20) never reaches WB
```

- Cycles 4-5: forwarding from EX/MEM into EX (`add x2` takes x1, `sw` takes x2 as store data).
- Cycle 6: the `lw` (0x10) is in EX and its consumer (0x14) is in ID, so PC and IF/ID are held and a bubble goes
  into EX. In cycle 8 the consumer is in EX and takes x3 from MEM/WB.
- Cycle 9: the taken `bne` (0x18) is in EX; the instructions at 0x1c and 0x20 are killed and fetch continues at 0x24.

## Waveform (GTKWave)

`trace` also writes `11_cpu_pipeline/sim/trace.vcd` (`$dumpfile` / `$dumpvars` depth 2: the testbench and the
pipeline CPU's own top-level wires). Run the test first, then from the repository root:

```powershell
.\run_test.bat 11_cpu_pipeline trace
gtkwave 11_cpu_pipeline/waves/trace.gtkw
```

`waves/trace.gtkw` shows the clock and reset, the instruction in each of the five stages (`w_if` ... `w_wb`),
`stall`, `flush` and `redirect`, `forward_a` / `forward_b`, the register write committed in WB, and the event text
printed by the testbench. `waves/trace_pc_filter.txt` is the translate filter that shows each stage address as
assembly text; `ffffffff` is a bubble.

Cycle n of the text diagram is on screen from `25 + 10n` ns to `35 + 10n` ns: forwarding in cycles 4-5
(65-85 ns), the load-use stall in cycle 6 (85-95 ns) and the flush in cycle 9 (115-125 ns).

![GTKWave: forwarding, load-use stall and flush in the 5-stage pipeline (trace program)](waves/pipeline_trace.png)

### Waveforms of the branch test

`branch` also writes `11_cpu_pipeline/sim/branch.vcd` (`$dumpvars` depth 2, like `trace`). Run it, then from the repository root:

```powershell
.\run_test.bat 11_cpu_pipeline branch
gtkwave 11_cpu_pipeline/waves/branch.gtkw
```

`waves/branch.gtkw` shows the instruction in each stage (`w_if` ... `w_wb`), `ex_branch_taken`, `id_ex_jump`, `id_ex_jalr`, `redirect`, `flush`, `stall`, `redirect_pc` and the register write committed in WB. `waves/branch_pc_filter.txt` is the translate filter for the stage addresses: `X` marks a wrong-path instruction, `T` / `N` mark a branch that is taken / not taken, and `ffffffff` is a bubble. The loop branch `bne` at 0x60 is taken three times and not taken once (at 435 ns), so it has no `T` / `N` mark: read `ex_branch_taken`. Cycle n starts at `25 + 10n` ns. The wrong-path instructions (`X`) appear in `w_if` and `w_id` but never in `w_ex`, `w_mem` or `w_wb`.

Conditional branches, 65-225 ns: `beq` (0x14), `blt` (0x28), `bge` (0x38) and `bgeu` (0x44) are taken and each flushes two instructions; `bne` (0x20) and `bltu` (0x34) are not taken and cost nothing. The flushes start at 95, 145, 185 and 215 ns.

![GTKWave: taken and not-taken conditional branches, first half](waves/branch_cond_flush_a.png)

![GTKWave: taken and not-taken conditional branches, second half](waves/branch_cond_flush_b.png)

[Full-width screenshot](waves/branch_cond_flush.png)

JAL, JALR and a load-use stall before a branch, 435-595 ns: `jal` (0x64) flushes at 445 ns, `jalr` (0x7c) at 505 ns, then `lw` (0x8c) followed by `beq` (0x90) stalls at 545 ns and the branch flushes at 565 ns.

![GTKWave: JAL, JALR and a load-use stall before a branch, first half](waves/branch_jal_jalr_stall_a.png)

![GTKWave: JAL, JALR and a load-use stall before a branch, second half](waves/branch_jal_jalr_stall_b.png)

[Full-width screenshot](waves/branch_jal_jalr_stall.png)

A JALR whose target register was just loaded, 595-755 ns: `lw x13` (0xa8) followed by `jalr` (0xac) stalls at 625 ns, the `jalr` flushes at 645 ns and `jal` (0xb8) at 675 ns. The program ends in the `jal x0, 0` halt loop at 0xc8, which keeps redirecting to itself; the test stops counting when it first reaches EX.

![GTKWave: load then JALR, a JAL, and the halt loop, first half](waves/branch_jalr_load_halt_a.png)

![GTKWave: load then JALR, a JAL, and the halt loop, second half](waves/branch_jalr_load_halt_b.png)

[Full-width screenshot](waves/branch_jalr_load_halt.png)
