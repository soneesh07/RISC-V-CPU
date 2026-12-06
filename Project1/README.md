# Project 1: Boolean Logic

Foundation of the whole CPU: logic gates, multiplexers and demultiplexers, built hierarchically from a single NAND gate in Verilog (the Nand2Tetris Project 1 chip set, plus a few 32-bit and decoder parts added for RV32I).

| | |
|---|---|
| **Roadmap part** | Foundation (Nand2Tetris) |
| **Depends on** | Nothing (starts from NAND) |
| **Used by** | Every later project (the 32-bit muxes and decoder are used by the register file and ImmGen) |

## Modules (`src/`)

### Basic logic

| Module | File | Function |
|---|---|---|
| `Nand` | `nand.v` | Primitive gate: `out = ~(a & b)` |
| `Not` | `not.v` | Built from NAND |
| `And` | `and.v` | NAND + NOT |
| `Or` | `or.v` | Built from NAND/NOT |
| `Xor` | `xor.v` | Built from the gates above |

### Switching logic

| Module | File | Function |
|---|---|---|
| `Mux` | `mux.v` | 2:1 multiplexer |
| `Dmux` | `dmux.v` | 1:2 demultiplexer |
| `Dmux4way` | `dmux4way.v` | 1:4 demultiplexer |
| `Dmux8way` | `dmux8way.v` | 1:8 demultiplexer |
| `Decoder` | `decoder.v` | 3-to-8 decoder with enable (used for register-file write selection) |

### Multi-bit logic

| Module | File | Function |
|---|---|---|
| `Not16`, `And16`, `Or16` | `not16.v`, `and16.v`, `or16.v` | 16-bit bitwise gates |
| `Mux16` | `mux16.v` | 2 x 16-bit multiplexer |
| `Or8way`, `And8way` | `or8way.v`, `and8way.v` | 8-input reductions |
| `Mux4way16`, `Mux8way16` | `mux4way16.v`, `mux8way16.v` | 4 / 8 x 16-bit multiplexers |

### 32-bit additions for RV32I

| Module | File | Function |
|---|---|---|
| `Mux32` | `mux32.v` | 2 x 32-bit multiplexer (two `Mux16`) |
| `Mux8way32` | `mux8way32.v` | 8 x 32-bit multiplexer (two `Mux8way16`); used by the register-file read ports and by `ImmGen` |

## Design approach

Bottom-up and hierarchical: every chip is built from previously verified chips rather than from Verilog operators.

```text
NAND
 |-- NOT, AND, OR, XOR
      |-- MUX, DMUX, Decoder
           |-- 16-bit: Not16, And16, Or16, Mux16
                |-- Multi-way: Or8way, Mux4way16, Mux8way16, Dmux4way, Dmux8way
                     |-- 32-bit: Mux32, Mux8way32
```

Example: AND is NAND followed by NOT.

```text
a -----+
       NAND --- NOT --- out
b -----+
```

## Verification (`tb/`)

Every module has a self-checking testbench named `<module>_tb.v`. Testbenches apply inputs, wait for the logic to settle, compare with the expected value, and print `PASS` or `FAIL`.

- Small circuits (NAND, AND, OR, XOR, MUX, DMUX): all input combinations.
- 16-bit and multi-way circuits: representative vectors covering each select value and data pattern.
- `mux32_tb.v`: low/upper-half independence, LSB/MSB, all zeros/ones, and select switching.
- `mux8way32_tb.v`: all 8 select values with a different pattern on every input.

NAND truth table (all four combinations checked):

| a | b | out |
|---|---|-----|
| 0 | 0 | 1 |
| 0 | 1 | 1 |
| 1 | 0 | 1 |
| 1 | 1 | 0 |

## Running the tests

From the repository root (PowerShell, Icarus Verilog on PATH):

```powershell
.\run_test.bat Project1 nand
.\run_test.bat Project1 mux32
.\run_test.bat Project1 mux8way32
```

`MODULE` is the file name without `_tb.v`: `nand`, `not`, `and`, `or`, `xor`, `mux`, `dmux`, `and16`, `not16`, `or16`, `mux16`, `or8way`, `and8way`, `mux4way16`, `mux8way16`, `dmux4way`, `dmux8way`, `decoder`, `mux32`, `mux8way32`.

Compiled output goes to `Project1/sim/` (ignored by Git).
