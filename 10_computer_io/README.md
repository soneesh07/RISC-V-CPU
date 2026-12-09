# 10_computer_io: Memory Map and Basic I/O (a complete computer)

## What happens here

A CPU alone cannot talk to anything. Here an address decoder looks at every data address and sends the access to RAM or to an I/O register. A program lights LEDs, reads switches or prints a character with ordinary loads and stores (memory-mapped I/O).

## Details

The CPU from 08_cpu_single_cycle is put together with RAM and a few memory-mapped I/O registers behind an address decoder, so a program can talk to the outside world with ordinary loads and stores. Everything is checked in simulation.

```text
                         +--> RAM  (DataMem, 4 KB)
Rv32iCpu --data bus--> AddrDecoder
(EXT_BUS = 1)            +--> I/O block (IoRegs): LED, SWITCH, CONSOLE
                         +--> anything else: unmapped
```

The instruction memory is not on this bus: it is a separate memory inside the CPU that the PC reads directly (a Harvard design, as in the earlier projects). So a program can not read its own code with a load.

The pipelined CPU can be put behind the same bus: see `Rv32iPipelineComputer` in [`11_cpu_pipeline`](../11_cpu_pipeline/README.md).

## Memory map (data side)

| Address | What | Access |
|---|---|---|
| `0x00000000` - `0x00000FFF` | RAM, 4 KB (byte, halfword and word access) | read / write |
| `0x10000000` | `LED`: 32-bit output register, 0 after reset | word read / write |
| `0x10000004` | `SWITCH`: reads the `switches` input | word read only (writes ignored) |
| `0x10000008` | `CONSOLE`: the low byte of the word written is a character | word write only (reads 0) |
| `0x1000000C` | unused register | reads 0, writes ignored |
| anything else | unmapped | reads 0, writes ignored |

Rules worth knowing:

- The I/O registers take word accesses only (`lw` / `sw`). A byte or halfword store to them does nothing, and a byte or halfword load from them returns 0.
- An unmapped address does not wrap around into RAM. For example `0x1600` is not `0x600`, and `0x80000600` is not `0x600` either. The decoder looks at all 32 address bits.
- `CONSOLE` has no hardware behind it. It produces a one-cycle strobe `console_we` with the character in `console_data`, and the testbench prints it. It is a debug output for simulation, not a UART.
- `rst` clears the LED register and blocks I/O writes. (The CPU itself only resets its PC.)

## Modules

| Module | File | Purpose |
|---|---|---|
| `AddrDecoder` | `src/addr_decoder.v` | Address to `sel_ram` / `sel_io` (never both) |
| `IoRegs` | `src/io_regs.v` | The LED, SWITCH, CONSOLE and unused registers |
| `Rv32iComputer` | `src/computer.v` | CPU + decoder + RAM (`DataMem` from 06_memory_system) + I/O, with the read-data mux |

`Rv32iComputer` ports: `clk`, `rst`, `switches` (input), `led_out`, `led_we`, `console_we`, `console_data`, and the same `dbg_*` outputs as the CPU.

### How the CPU was changed

`Rv32iCpu` has a new parameter `EXT_BUS` (default 0) and bus ports `bus_addr`, `bus_wdata`, `bus_funct3`, `bus_read`, `bus_write`, `bus_rdata`. With `EXT_BUS = 0` it uses its own `DataMem` exactly as before, so 08_cpu_single_cycle and 09_test_programs and their tests did not change. `Rv32iComputer` sets `EXT_BUS = 1`: the data accesses then go out on the bus, `bus_rdata` comes back from the decoder / RAM / I/O, and the CPU's own `DataMem` is switched off. The `bus_*` outputs are always driven, so they are also visible in waveforms.

## The programs (embedded in `tb/computer_tb.v`)

| Program | What it does | Result |
|---|---|---|
| `led_count` | Walking one on the LEDs (1, 2, 4 ... 0x80, then 0), reads the LED register back | `s1 = 0xFF`, `s2 = 0x80`, LED write log `1 2 4 8 10 20 40 80 0` |
| `switch_echo` | Reads SWITCH until it is 0, sets `LED = switch + 1` and sums the values | switches `03 A5 0F 00`: LED log `04 A6 10 0`, `s1 = 0xB7` |
| `hello` | Builds `"Hello, RV32I!\n"` in RAM and prints it through CONSOLE with `lbu` | prints `Hello, RV32I!`, `s1 = 14` |
| `map_probe` | Probes the memory map from software: RAM, LED readback, read-only SWITCH, CONSOLE and unused reads, byte / halfword access to I/O, four unmapped addresses, and that none of them changes RAM | only one LED write happens (`0xA5`), all probed reads give 0, RAM `0x600` is untouched |

Each program is written into its computer's instruction memory by `computer_tb.v`, as machine code with the assembly in the comments.

## Testing (`tb/`)

| Testbench | Checks | What it covers |
|---|---|---|
| `addr_decoder_tb.v` | 82120 | Both region edges, the addresses just outside them, `0x80000600` and `0x10000600`, every single-bit address (also on top of the two base addresses), 20000 random and near-boundary addresses against a plain range comparison, never both selects |
| `io_regs_tb.v` | 45 | LED write / readback / reset, SWITCH follows the input and ignores writes, CONSOLE strobe and byte, unused register, byte and halfword access for all 7 non-word `funct3` values, `sel = 0`, `mem_read = 0`, reset blocks writes |
| `computer_tb.v` | 4 programs | Runs the four programs on four `Rv32iComputer` instances. Per program: all 32 registers, RAM words, final LED value, the ordered log of every LED / CONSOLE write, the number of SWITCH reads, the final PC, and that the CPU's own `DataMem` stayed unused |

In `computer_tb.v`, the nth word read of SWITCH returns the nth value of that program's switch script.

### Expected values

The expected values were computed with an external RISC-V reference (an emulator with a model of the memory map above) and typed into `computer_tb.v`. They are not produced by the RTL. The memory-map model was written from the rules above, not from the Verilog, so the RTL and the reference can disagree. This is a check against a second implementation by the same author, not against an official specification of this particular memory map. The reference is not part of this repository.

I also checked that the tests catch mistakes. I broke the decoder, `IoRegs`, the wiring and the CPU's bus switch on purpose in 10 different ways (for example a wrong I/O block size, RAM mirrored at 0x2000, byte access allowed on I/O, the switch register writable as the LED, reset not clearing the LED, RAM written for unmapped addresses, RAM given the wrong `funct3`, the CPU ignoring `EXT_BUS`, the console character taken from the wrong byte) and at least one testbench failed every time. One more mutation, unmapped reads returning `ram_rdata`, passes because it changes nothing: RAM already returns 0 when it is not selected. Making it a real bug by also removing the `sel_ram` gating on the RAM read is caught.

## Running

From the repository root in PowerShell:

```powershell
.\run_test.bat 10_computer_io addr_decoder
.\run_test.bat 10_computer_io io_regs
.\run_test.bat 10_computer_io computer
```

A good run of `computer` prints `Hello, RV32I!` (from the console register), a `PASS` line per program, and ends with `ALL TESTS PASSED`.
