# 11_cpu_pipeline: 5-stage pipelined RV32I CPU (optional Part 14)

Status: **Steps 0-4 done**. Step 5 not started.

## Step 4: branch handling

Branches and jumps resolve in EX (predict not-taken). A taken branch, JAL or JALR redirects the PC and
flushes IF/ID and ID/EX, a 2-cycle penalty. Flush wins over stall.
Test: `branch` (program `tb/branch.s`: all six branch types, backward loop, JAL, JALR, load then branch,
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
Tests: `hazard` (program `tb/hazard.s`: load-use on rs1, rs2, store data and address, chained loads, load into x0,
no stall with one instruction between, no false stall on LUI; 6 stall cycles counted exactly; registers and
memory equal to the single-cycle CPU) and `hazard_unit` (exhaustive, 262144 vectors).
Run: `.\run_test.bat 11_cpu_pipeline hazard` and `... hazard_unit`.
A branch right after a load is covered by the Step 4 test.

## Step 2: forwarding

`src/forwarding_unit.v` forwards EX/MEM (newest) and MEM/WB into EX, including store data; WB to ID bypass added.
Tests: `forwarding` and `forwarding_unit` pass; `pipeline_basic` still passes.

## Step 1: pipeline registers

Files: `src/rv32i_pipeline_cpu.v` (`Rv32iPipelineCpu`), `tb/pipeline_basic.s` / `.hex` (test program),
`tb/pipeline_basic_tb.v` (test). Run: `.\run_test.bat 11_cpu_pipeline pipeline_basic`.

- Four pipeline registers (IF/ID, ID/EX, EX/MEM, MEM/WB) carry the data and the control signals.
- Branches and jumps are resolved in EX and redirect the PC, but there is **no flush yet**, so the two
  instructions fetched behind a taken branch or jump still run (Step 4).
- No forwarding and no stall yet: the register file is written at the end of WB, so a result can be read
  only 4 or more instructions after the producer. The test program has 3 nops between dependent
  instructions. `stall` and `flush` are wires tied to 0 for Steps 3 and 4.
- The test runs the program on the single-cycle CPU and on the pipeline at once and compares all
  registers and all data-memory bytes, and also checks them against values from `rvsim.py`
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
| 5 | Verification and CPI comparison | all programs match single-cycle and the Python reference |

Rules: one step at a time, a step is finished only when its test passes, one commit per step.

Reused modules (not rewritten): `PC`, `InstrMem`, `InstrDecoder`, `ImmGen`, `ControlUnit`,
`Regfile`, `Alu32`, `BranchCond`, `NextPc`, `DataMem`.

## Baseline: single-cycle CPU

The single-cycle CPU completes one instruction per clock cycle, so cycles = instructions
and CPI = 1.00 by construction. The instruction counts below are the numbers printed by
the existing tests (`09_assembler_programs programs`, `10_computer_io computer`, run on
2026-12-07, all passing). The pipeline columns are filled in during Step 5, not before.

| Program | Test | Instructions | Single-cycle CPI | Pipeline cycles | Pipeline CPI |
|---|---|---|---|---|---|
| fib | `09_assembler_programs programs` | 84 | 1.00 | TBD | TBD |
| sum_array | `09_assembler_programs programs` | 81 | 1.00 | TBD | TBD |
| mul | `09_assembler_programs programs` | 110 | 1.00 | TBD | TBD |
| bubble_sort | `09_assembler_programs programs` | 252 | 1.00 | TBD | TBD |
| byte_ops | `09_assembler_programs programs` | 381 | 1.00 | TBD | TBD |
| test_prog | `08_cpu_single_cycle cpu` | 57 (to the halt loop, from the 08 README) | 1.00 | TBD | TBD |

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

Pipeline cycles should be close to
`instructions + load-use stalls + 2 x (taken branches + jumps) + 4` (pipeline fill).
