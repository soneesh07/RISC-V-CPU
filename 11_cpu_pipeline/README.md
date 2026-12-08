# 11_cpu_pipeline: 5-stage pipelined RV32I CPU (optional Part 14)

Status: **Steps 0-5 done**. Part 14 is complete.

## Step 5: verification and CPI comparison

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
4 cycles of pipeline fill). The final `j done` counts as 1 instruction, which is how the instruction counts in the
baseline table were made. Its own redirect is not counted as a flush: the program is finished when it retires.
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

Pipeline diagram (`.\run_test.bat 11_cpu_pipeline trace`, embedded trace program, self-checking: 1 stall, 1 flush,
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

### Waveform (GTKWave)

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

Not done: a pipelined version of the `10_computer_io` computer (optional).

## Step 4: branch handling

Branches and jumps resolve in EX (predict not-taken). A taken branch, JAL or JALR redirects the PC and
flushes IF/ID and ID/EX, a 2-cycle penalty. Flush wins over stall.
Test: `branch` (embedded program: all six branch types, backward loop, JAL, JALR, load then branch,
load then JALR; 12 flushes and 2 stalls counted; wrong-path register writes, stores and jumps never commit).
Run: `.\run_test.bat 11_cpu_pipeline branch`.
With a 2-cycle flush, a jump target never needs EX/MEM forwarding of PC + 4; it gets the link value
through the WB to ID bypass.

## Step 3: hazard detection and load-use stall

`src/hazard_unit.v` (`HazardUnit`): stall when the instruction in EX is a load (`rd != x0`) whose `rd` equals
a register the instruction in ID really reads. LUI, AUIPC and JAL read no registers, and only R, S and B types
read rs2, so there are no false stalls. On a stall PC and IF/ID are held and a bubble (all controls 0) goes into
ID/EX; the load then reaches MEM/WB and forwarding supplies the value, so the penalty is exactly 1 cycle.
A stall cannot coincide with a branch/jump redirect (a stall needs a load in EX).
Tests: `hazard` (embedded program: load-use on rs1, rs2, store data and address, chained loads, load into x0,
no stall with one instruction between, no false stall on LUI; 6 stall cycles counted exactly; registers and
memory equal to the single-cycle CPU) and `hazard_unit` (exhaustive, 262144 vectors).
Run: `.\run_test.bat 11_cpu_pipeline hazard` and `... hazard_unit`.
A branch right after a load is covered by the Step 4 test.

## Step 2: forwarding

`src/forwarding_unit.v` forwards EX/MEM (newest) and MEM/WB into EX, including store data; WB to ID bypass added.
Tests: `forwarding` and `forwarding_unit` pass; `pipeline_basic` still passes.

## Step 1: pipeline registers

Files: `src/rv32i_pipeline_cpu.v` (`Rv32iPipelineCpu`), `tb/pipeline_basic_tb.v` (test, with the test program embedded). Run: `.\run_test.bat 11_cpu_pipeline pipeline_basic`.

- Four pipeline registers (IF/ID, ID/EX, EX/MEM, MEM/WB) carry the data and the control signals.
- Branches and jumps are resolved in EX and redirect the PC, but there is **no flush yet**, so the two
  instructions fetched behind a taken branch or jump still run (Step 4).
- No forwarding and no stall yet: the register file is written at the end of WB, so a result can be read
  only 4 or more instructions after the producer. The test program has 3 nops between dependent
  instructions. `stall` and `flush` are wires tied to 0 for Steps 3 and 4.
- The test runs the program on the single-cycle CPU and on the pipeline at once and compares all
  registers and all data-memory bytes, and also checks them against values from the external reference
  (reference: 58 instructions, halts at `pc = 0xec`).
- Expected on a pass: `PASS: ... pipeline matches single-cycle CPU and reference`.

The single-cycle CPU (`08_cpu_single_cycle`) and the computer (`10_computer_io`)
are not modified. They are the reference for every comparison here.

Stages: IF -> ID -> EX -> MEM -> WB

## Plan

| Step | Work | Test gate |
|---|---|---|
| 1 | Pipeline registers (IF/ID, ID/EX, EX/MEM, MEM/WB) | hazard-free programs match the single-cycle CPU |
| 2 | Forwarding (EX/MEM and MEM/WB into EX, WB to ID bypass) | dependent ALU chains correct, no stall |
| 3 | Hazard detection and stalling (load-use) | load followed by use correct, exactly 1 stall |
| 4 | Branch handling (resolve in EX, predict not-taken, flush) | branches and jumps correct, wrong path never commits |
| 5 | Verification and CPI comparison | all programs match single-cycle and the reference values (done: `verify`, `trace`) |

Rules: one step at a time, a step is finished only when its test passes, one commit per step.

Reused modules (not rewritten): `PC`, `InstrMem`, `InstrDecoder`, `ImmGen`, `ControlUnit`,
`Regfile`, `Alu32`, `BranchCond`, `NextPc`, `DataMem`.

## Baseline: single-cycle CPU

The single-cycle CPU completes one instruction per clock cycle, so cycles = instructions
and CPI = 1.00 by construction. The instruction counts below are the numbers printed by
the existing tests (`09_assembler_programs programs`, `10_computer_io computer`, run on
2026-12-07, all passing). The pipeline columns were filled in by Step 5 (`verify`).

| Program | Test | Instructions | Single-cycle CPI | Pipeline cycles | Pipeline CPI |
|---|---|---|---|---|---|
| fib | `09_assembler_programs programs` | 84 | 1.00 | 108 | 1.286 |
| sum_array | `09_assembler_programs programs` | 81 | 1.00 | 117 | 1.444 |
| mul | `09_assembler_programs programs` | 110 | 1.00 | 164 | 1.491 |
| bubble_sort | `09_assembler_programs programs` | 252 | 1.00 | 368 | 1.460 |
| byte_ops | `09_assembler_programs programs` | 381 | 1.00 | 538 | 1.412 |
| test_prog | `08_cpu_single_cycle cpu` | 57 (to the halt loop, from the 08 README) | 1.00 | 87 | 1.526 |

Optional extras for the pipelined computer (only if wanted): `led_count` 39, `switch_echo` 25,
`hello` 104, `map_probe` 42 instructions (from `10_computer_io computer`).

## Proposed design choices (defaults for Steps 1-4)

- Classic 5-stage pipeline, one instruction fetched per cycle.
- Branches and jumps resolve in EX; predict not-taken; flush IF/ID and ID/EX when taken.
- Forwarding into the EX inputs from EX/MEM (newest) and MEM/WB; store data is forwarded too.
- The register file writes on the clock edge and reads combinationally, so an instruction in
  ID can read a stale value while another is in WB: add a WB to ID bypass.
- At the start of Step 1, check the `DataMem` and `InstrMem` read timing and fit the stage
  boundaries to it.

## Sanity check for Step 5

Pipeline cycles = `instructions + load-use stalls + 2 x (taken branches + jumps) + 4` (pipeline fill).
`verify` checks that this holds exactly for every program (see the Step 5 table above).
