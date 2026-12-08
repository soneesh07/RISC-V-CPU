#!/usr/bin/env python3
"""Part 14 Step 5: reference files for tb/verify_tb.v, made with the Python reference simulator.

Usage (from the repo root):  python 11_cpu_pipeline/tools/gen_reference.py

For each program it runs 09_assembler_programs/tools/rvsim.py with a trace and writes, into
11_cpu_pipeline/tb/ref/:
  <name>_regs.hex  32 lines   final value of x0..x31 (registers never written are 0)
  <name>_mem.hex   1024 lines final data memory as little-endian 32-bit words (4096 bytes)
  <name>_meta.hex  5 lines    halt_pc, I, T, S, program length in words (all hex), where
        I = instructions executed, counting the final 'j done' once (the numbers in the README baseline)
        T = taken branches and jumps, not counting the final 'j done' (its own flush is never
            needed: the program is finished when it retires)
        S = load-use stalls: a load immediately followed (in execution order) by an instruction
            that really reads the load's rd (rd != x0; LUI/AUIPC/JAL read no registers; only
            R, S and B types read rs2).
These counts are derived from the instruction trace only; they share no code with the RTL.
The expected pipeline cycle count is  I + S + 2*T + 4  (4 = pipeline fill).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
sys.path.insert(0, os.path.join(ROOT, '09_assembler_programs', 'tools'))
import rvsim  # noqa: E402

PROGRAMS = {
    'test_prog':   '08_cpu_single_cycle/tb/test_prog.hex',
    'fib':         '09_assembler_programs/programs/fib.hex',
    'sum_array':   '09_assembler_programs/programs/sum_array.hex',
    'mul':         '09_assembler_programs/programs/mul.hex',
    'bubble_sort': '09_assembler_programs/programs/bubble_sort.hex',
    'byte_ops':    '09_assembler_programs/programs/byte_ops.hex',
}
OUT = os.path.join(ROOT, '11_cpu_pipeline', 'tb', 'ref')


def load_use(prev_word, word):
    """True if `word` (in ID) must stall behind the load `prev_word` (in EX)."""
    if (prev_word & 0x7F) != 0x03:
        return False
    rd = (prev_word >> 7) & 31
    if rd == 0:
        return False
    op = word & 0x7F
    uses_rs1 = op not in (0x37, 0x17, 0x6F)          # LUI, AUIPC, JAL
    uses_rs2 = op in (0x33, 0x23, 0x63)              # R, S, B
    return (uses_rs1 and rd == (word >> 15) & 31) or (uses_rs2 and rd == (word >> 20) & 31)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, rel in PROGRAMS.items():
        words = [int(l, 16) for l in open(os.path.join(ROOT, rel)).read().split()]
        trace = []
        regs, rd32, mem, pc, steps = rvsim.run(words, 1000000, trace)
        assert trace[-1][2] == trace[-1][0], f"{name}: did not reach a jump-to-self"
        halt_pc = trace[-1][0]
        body = trace[:-1]                              # everything before the final 'j done'
        taken = sum(1 for (p, w, n) in body if n != p + 4)
        stalls = sum(1 for k in range(1, len(trace)) if load_use(trace[k - 1][1], trace[k][1]))
        with open(os.path.join(OUT, f'{name}_regs.hex'), 'w') as f:
            f.write(''.join(f'{r & 0xFFFFFFFF:08x}\n' for r in regs))
        with open(os.path.join(OUT, f'{name}_mem.hex'), 'w') as f:
            for a in range(0, 4096, 4):
                f.write(f'{sum(mem.get(a + i, 0) << (8 * i) for i in range(4)):08x}\n')
        with open(os.path.join(OUT, f'{name}_meta.hex'), 'w') as f:
            f.write(''.join(f'{v:08x}\n' for v in (halt_pc, steps, taken, stalls, len(words))))
        print(f'{name:12s} halt_pc=0x{halt_pc:x}  I={steps:4d}  T={taken:3d}  S={stalls:3d}  '
              f'cycles={steps + stalls + 2 * taken + 4}')


if __name__ == '__main__':
    main()
