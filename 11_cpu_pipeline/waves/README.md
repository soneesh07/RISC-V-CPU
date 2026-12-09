# 11_cpu_pipeline/waves: GTKWave views

Open a view from the repository root after running the matching test (the test writes the VCD into `11_cpu_pipeline/sim/`, which is not tracked).

| Test | Run | View | Translate filter | Screenshots |
|---|---|---|---|---|
| `trace` | `.\run_test.bat 11_cpu_pipeline trace` | `gtkwave 11_cpu_pipeline/waves/trace.gtkw` | `trace_pc_filter.txt` | `pipeline_trace.png` |
| `branch` | `.\run_test.bat 11_cpu_pipeline branch` | `gtkwave 11_cpu_pipeline/waves/branch.gtkw` | `branch_pc_filter.txt` | `branch_cond_flush.png`, `branch_jal_jalr_stall.png`, `branch_jalr_load_halt.png` |

A translate filter turns each stage address into assembly text, and `ffffffff` into a bubble. In `branch_pc_filter.txt`, `X` marks a wrong-path instruction and `T` / `N` mark a branch that is taken / not taken. The loop branch `bne` at 0x60 is taken three times and not taken once (at 435 ns), so it has no `T` / `N` mark: read `ex_branch_taken`.

The explanation of what each screenshot shows is in the [pipeline README](../README.md#waveform-gtkwave).
