# 01_logic_gates: Boolean Logic

## What happens here

Every chip in a processor can be built from one gate. This part starts with NAND and combines it into NOT, AND, OR and XOR, then into the circuits that route data: a multiplexer picks one of several inputs, a demultiplexer sends one input to one of several outputs, and a decoder turns a binary number into a single active line. Later parts use these to choose operands, immediates and registers.

## Details

The base of the whole CPU. Here I build the logic gates, multiplexers and demultiplexers in Verilog, starting from a single NAND gate (Nand2Tetris Project 1). I also added a few parts I needed later for RV32I: 32-bit muxes and a decoder.

Everything is built bottom-up: each chip is made from chips I had already tested, not from Verilog operators.

```text
NAND
 |-- NOT, AND, OR, XOR
      |-- MUX, DMUX, Decoder
           |-- 16-bit: Not16, And16, Or16, Mux16
                |-- multi-way: Or8way, And8way, Mux4way16, Mux8way16, Dmux4way, Dmux8way
                     |-- 32-bit: Mux32, Mux8way32
```

For example, AND is a NAND followed by a NOT:

```text
a -----+
       NAND --- NOT --- out
b -----+
```

## Modules (`src/`)

| Group | Modules |
|---|---|
| Basic logic | `Nand`, `Not`, `And`, `Or`, `Xor` |
| Switching | `Mux`, `Dmux`, `Dmux4way`, `Dmux8way`, `Decoder` (3-to-8 with enable) |
| 16-bit | `Not16`, `And16`, `Or16`, `Mux16` |
| Multi-way | `Or8way`, `And8way`, `Mux4way16`, `Mux8way16` |
| 32-bit (for RV32I) | `Mux32`, `Mux8way32` |

`Mux8way32` is used by the register file read ports and by the immediate generator, and `Decoder` is used for register-file write selection.

## Testing (`tb/`)

Each module has its own testbench, `<module>_tb.v`. It applies inputs, waits for the logic to settle, compares the output with the expected value, and prints `PASS` or `FAIL`.

- Small circuits (NAND, AND, OR, XOR, MUX, DMUX): every input combination.
- 16-bit and multi-way circuits: test vectors covering every select value and several data patterns.
- `Mux32`: lower and upper halves independent, LSB and MSB, all zeros and all ones, rapid select switching.
- `Mux8way32`: all 8 select values with a different pattern on each input.

NAND truth table (all four rows checked):

| a | b | out |
|---|---|-----|
| 0 | 0 | 1 |
| 0 | 1 | 1 |
| 1 | 0 | 1 |
| 1 | 1 | 0 |

## Running the tests

From the repository root in PowerShell:

```powershell
.\run_test.bat 01_logic_gates nand
.\run_test.bat 01_logic_gates mux32
.\run_test.bat 01_logic_gates mux8way32
```

The module name is the testbench file name without `_tb.v`: `nand`, `not`, `and`, `or`, `xor`, `mux`, `dmux`, `and16`, `not16`, `or16`, `mux16`, `or8way`, `and8way`, `mux4way16`, `mux8way16`, `dmux4way`, `dmux8way`, `decoder`, `mux32`, `mux8way32`.
