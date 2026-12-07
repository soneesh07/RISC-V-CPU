#!/usr/bin/env python3
"""Reference RV32I simulator for the CPU's instruction set (used to cross-check the RTL).

Supports LB LH LW LBU LHU and SB SH SW. The CPU only does aligned halfword and word
accesses, so a misaligned LH/LHU/LW/SH/SW raises an exception here instead of guessing.

Usage: python rvsim.py prog.hex [max_steps]
Runs until the program reaches a jump-to-self (a 'done: j done' loop), then prints
the registers and non-zero data memory words.
"""
import sys
M = 0xFFFFFFFF


def sx(v, b):
    v &= (1 << b) - 1
    return v - (1 << b) if v >> (b - 1) else v


def bad(w, pc):
    raise Exception(f"unsupported instruction {w:08x} at pc {pc:x}")


def run(words, max_steps=100000, trace=None):
    """Run the program. If trace is a list, append (pc, word, next_pc) for every
    instruction executed (including the final halt-loop instruction)."""
    regs, mem, pc, steps = [0] * 32, {}, 0, 0
    def rd_mem(a, n):                      # n bytes, little-endian, unsigned
        if a % n: raise Exception(f"misaligned {n}-byte load at address 0x{a:x}")
        return sum(mem.get(a + i, 0) << (8 * i) for i in range(n))
    def wr_mem(a, v, n):
        if a % n: raise Exception(f"misaligned {n}-byte store at address 0x{a:x}")
        for i in range(n): mem[a + i] = (v >> (8 * i)) & 0xFF
    rd32 = lambda a: rd_mem(a, 4)
    while steps < max_steps:
        w = words[pc // 4] if pc // 4 < len(words) else 0x13
        steps += 1
        op, rd, f3, r1, r2, f7 = w & 0x7F, (w >> 7) & 31, (w >> 12) & 7, (w >> 15) & 31, (w >> 20) & 31, w >> 25
        a, b, npc, res, iimm = regs[r1], regs[r2], pc + 4, None, sx(w >> 20, 12)
        if op == 0x33:
            res = {0: (a - b if f7 else a + b), 1: a << (b & 31), 2: int(sx(a, 32) < sx(b, 32)), 3: int(a < b),
                   4: a ^ b, 5: ((sx(a, 32) >> (b & 31)) if f7 else a >> (b & 31)), 6: a | b, 7: a & b}[f3]
        elif op == 0x13:
            im = iimm & M
            res = {0: a + im, 1: a << r2, 2: int(sx(a, 32) < iimm), 3: int(a < im), 4: a ^ im,
                   5: ((sx(a, 32) >> r2) if f7 else a >> r2), 6: a | im, 7: a & im}[f3]
        elif op == 0x03:
            ad = (a + iimm) & M
            res = {0: lambda: sx(rd_mem(ad, 1), 8), 1: lambda: sx(rd_mem(ad, 2), 16), 2: lambda: rd_mem(ad, 4),
                   4: lambda: rd_mem(ad, 1), 5: lambda: rd_mem(ad, 2)}.get(f3, lambda: bad(w, pc))()
        elif op == 0x23:
            ad = (a + sx(((w >> 25) << 5) | ((w >> 7) & 31), 12)) & M
            n = {0: 1, 1: 2, 2: 4}.get(f3) or bad(w, pc)
            wr_mem(ad, b, n)
        elif op == 0x63:
            im = sx((((w >> 31) & 1) << 12) | (((w >> 7) & 1) << 11) | (((w >> 25) & 0x3F) << 5) | (((w >> 8) & 0xF) << 1), 13)
            if {0: a == b, 1: a != b, 4: sx(a, 32) < sx(b, 32), 5: sx(a, 32) >= sx(b, 32), 6: a < b, 7: a >= b}[f3]:
                npc = (pc + im) & M
        elif op == 0x6F:
            im = sx((((w >> 31) & 1) << 20) | (((w >> 12) & 0xFF) << 12) | (((w >> 20) & 1) << 11) | (((w >> 21) & 0x3FF) << 1), 21)
            res, npc = pc + 4, (pc + im) & M
        elif op == 0x67: res, npc = pc + 4, ((a + iimm) & M) & ~1
        elif op == 0x37: res = w & 0xFFFFF000
        elif op == 0x17: res = pc + (w & 0xFFFFF000)
        else: raise Exception(f"unsupported instruction {w:08x} at pc {pc:x}")
        if res is not None and rd: regs[rd] = res & M
        if trace is not None: trace.append((pc, w, npc))
        if npc == pc: break
        pc = npc
    return regs, rd32, mem, pc, steps


if __name__ == '__main__':
    words = [int(l, 16) for l in open(sys.argv[1]).read().split()]
    regs, rd32, mem, pc, steps = run(words, int(sys.argv[2]) if len(sys.argv) > 2 else 100000)
    print(f"halted at pc=0x{pc:x} after {steps} instructions")
    for i in range(32): print(f"x{i:<2} = 0x{regs[i]:08x} ({regs[i] - (1 << 32) if regs[i] >> 31 else regs[i]})")
    for a in sorted({k & ~3 for k in mem}):
        print(f"mem[0x{a:x}] = 0x{rd32(a):08x}")
