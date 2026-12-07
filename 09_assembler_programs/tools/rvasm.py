#!/usr/bin/env python3
"""Tiny RV32I assembler for the Rv32iCpu (08_cpu_single_cycle).

Usage:  python rvasm.py prog.s -o prog.hex [-l prog.lst]
        python rvasm.py --selftest

Supports the CPU's instruction set (R/I ALU, LB LH LW LBU LHU, SB SH SW,
branches, JAL, JALR, LUI, AUIPC), ABI register names, labels, '#' comments and the pseudo-instructions
nop mv li j jr ret call neg not beqz bnez bltz bgez bgt ble bgtu bleu.
Output: one 32-bit hex word per line (readable by $readmemh).
"""
import re
import sys

ABI = {'zero': 0, 'ra': 1, 'sp': 2, 'gp': 3, 'tp': 4, 't0': 5, 't1': 6, 't2': 7,
       's0': 8, 'fp': 8, 's1': 9, 'a0': 10, 'a1': 11, 'a2': 12, 'a3': 13, 'a4': 14,
       'a5': 15, 'a6': 16, 'a7': 17, 's2': 18, 's3': 19, 's4': 20, 's5': 21,
       's6': 22, 's7': 23, 's8': 24, 's9': 25, 's10': 26, 's11': 27,
       't3': 28, 't4': 29, 't5': 30, 't6': 31}
RTYPE = {'add': (0, 0), 'sub': (0x20, 0), 'sll': (0, 1), 'slt': (0, 2), 'sltu': (0, 3),
         'xor': (0, 4), 'srl': (0, 5), 'sra': (0x20, 5), 'or': (0, 6), 'and': (0, 7)}
ITYPE = {'addi': 0, 'slti': 2, 'sltiu': 3, 'xori': 4, 'ori': 6, 'andi': 7}
SHIFT = {'slli': (0, 1), 'srli': (0, 5), 'srai': (0x20, 5)}
LOADS = {'lb': 0, 'lh': 1, 'lw': 2, 'lbu': 4, 'lhu': 5}      # funct3 = access size
STORES = {'sb': 0, 'sh': 1, 'sw': 2}
BTYPE = {'beq': 0, 'bne': 1, 'blt': 4, 'bge': 5, 'bltu': 6, 'bgeu': 7}


class AsmError(Exception):
    pass


def reg(tok, ln):
    tok = tok.strip()
    if tok in ABI:
        return ABI[tok]
    m = re.fullmatch(r'x(\d+)', tok)
    if m and int(m.group(1)) < 32:
        return int(m.group(1))
    raise AsmError(f"line {ln}: bad register '{tok}'")


def num(tok, ln):
    try:
        return int(tok.strip(), 0)
    except ValueError:
        raise AsmError(f"line {ln}: bad number '{tok}'")


def split_args(s):
    return [a.strip() for a in s.split(',')] if s.strip() else []


def mem_operand(tok, ln):
    m = re.fullmatch(r'\s*(-?\w*)\s*\(\s*(\w+)\s*\)\s*', tok)
    if not m:
        raise AsmError(f"line {ln}: bad memory operand '{tok}'")
    off = num(m.group(1), ln) if m.group(1) else 0
    return off, reg(m.group(2), ln)


def expand(op, args, ln):
    """Expand pseudo-instructions into real ones (fixed size, so labels stay valid)."""
    if op == 'nop': return [('addi', ['x0', 'x0', '0'])]
    if op == 'mv': return [('addi', [args[0], args[1], '0'])]
    if op == 'not': return [('xori', [args[0], args[1], '-1'])]
    if op == 'neg': return [('sub', [args[0], 'x0', args[1]])]
    if op == 'j': return [('jal', ['x0', args[0]])]
    if op == 'call': return [('jal', ['ra', args[0]])]
    if op == 'jr': return [('jalr', ['x0', '0(' + args[0] + ')'])]
    if op == 'ret': return [('jalr', ['x0', '0(ra)'])]
    if op == 'jal' and len(args) == 1: return [('jal', ['ra', args[0]])]
    if op == 'jalr' and len(args) == 1: return [('jalr', ['ra', '0(' + args[0] + ')'])]
    if op == 'beqz': return [('beq', [args[0], 'x0', args[1]])]
    if op == 'bnez': return [('bne', [args[0], 'x0', args[1]])]
    if op == 'bltz': return [('blt', [args[0], 'x0', args[1]])]
    if op == 'bgez': return [('bge', [args[0], 'x0', args[1]])]
    if op == 'bgt': return [('blt', [args[1], args[0], args[2]])]
    if op == 'ble': return [('bge', [args[1], args[0], args[2]])]
    if op == 'bgtu': return [('bltu', [args[1], args[0], args[2]])]
    if op == 'bleu': return [('bgeu', [args[1], args[0], args[2]])]
    if op == 'li':
        v = num(args[1], ln) & 0xFFFFFFFF
        sv = v - (1 << 32) if v >> 31 else v
        if -2048 <= sv < 2048:
            return [('addi', [args[0], 'x0', str(sv)])]
        hi = ((v + 0x800) >> 12) & 0xFFFFF
        lo = sv - ((hi << 12) if hi < 0x80000 else (hi << 12) - (1 << 32))
        lo = ((lo + 2048) & 0xFFF) - 2048
        return [('lui', [args[0], str(hi)]), ('addi', [args[0], args[0], str(lo)])]
    return [(op, args)]


def enc_r(f7, rs2, rs1, f3, rd, opc): return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | opc
def enc_i(imm, rs1, f3, rd, opc): return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | opc
def enc_s(imm, rs2, rs1, f3): return (((imm >> 5) & 0x7F) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 0x1F) << 7) | 0x23
def enc_b(imm, rs2, rs1, f3):
    return ((((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) |
            (f3 << 12) | (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | 0x63)
def enc_u(imm, rd, opc): return ((imm & 0xFFFFF) << 12) | (rd << 7) | opc
def enc_j(imm, rd):
    return ((((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) | (((imm >> 11) & 1) << 20) |
            (((imm >> 12) & 0xFF) << 12) | (rd << 7) | 0x6F)


def check_range(v, lo, hi, what, ln):
    if not lo <= v <= hi:
        raise AsmError(f"line {ln}: {what} {v} out of range [{lo}, {hi}]")


def encode(op, a, pc, labels, ln):
    def target(tok):
        if tok in labels: return labels[tok] - pc
        return num(tok, ln)
    if op in RTYPE:
        f7, f3 = RTYPE[op]
        return enc_r(f7, reg(a[2], ln), reg(a[1], ln), f3, reg(a[0], ln), 0x33)
    if op in ITYPE:
        v = num(a[2], ln); check_range(v, -2048, 2047, 'immediate', ln)
        return enc_i(v, reg(a[1], ln), ITYPE[op], reg(a[0], ln), 0x13)
    if op in SHIFT:
        f7, f3 = SHIFT[op]; v = num(a[2], ln); check_range(v, 0, 31, 'shift amount', ln)
        return enc_i((f7 << 5) | v, reg(a[1], ln), f3, reg(a[0], ln), 0x13)
    if op in LOADS:
        off, rs1 = mem_operand(a[1], ln); check_range(off, -2048, 2047, 'offset', ln)
        return enc_i(off, rs1, LOADS[op], reg(a[0], ln), 0x03)
    if op in STORES:
        off, rs1 = mem_operand(a[1], ln); check_range(off, -2048, 2047, 'offset', ln)
        return enc_s(off, reg(a[0], ln), rs1, STORES[op])
    if op in BTYPE:
        off = target(a[2]); check_range(off, -4096, 4094, 'branch offset', ln)
        if off & 1: raise AsmError(f"line {ln}: odd branch offset")
        return enc_b(off, reg(a[1], ln), reg(a[0], ln), BTYPE[op])
    if op == 'jal':
        off = target(a[1]); check_range(off, -(1 << 20), (1 << 20) - 2, 'jump offset', ln)
        return enc_j(off, reg(a[0], ln))
    if op == 'jalr':
        off, rs1 = mem_operand(a[1], ln); check_range(off, -2048, 2047, 'offset', ln)
        return enc_i(off, rs1, 0, reg(a[0], ln), 0x67)
    if op in ('lui', 'auipc'):
        v = num(a[1], ln); check_range(v, 0, 0xFFFFF, 'upper immediate', ln)
        return enc_u(v, reg(a[0], ln), 0x37 if op == 'lui' else 0x17)
    raise AsmError(f"line {ln}: unknown instruction '{op}'")


def assemble(text):
    items, labels, pc = [], {}, 0
    for ln, raw in enumerate(text.splitlines(), 1):
        line = re.sub(r'(#|//).*$', '', raw).strip()
        while True:
            m = re.match(r'([A-Za-z_.][\w.]*)\s*:\s*(.*)$', line)
            if not m: break
            if m.group(1) in labels: raise AsmError(f"line {ln}: duplicate label '{m.group(1)}'")
            labels[m.group(1)] = pc
            line = m.group(2)
        if not line or line.startswith('.'):
            continue
        parts = line.split(None, 1)
        op = parts[0].lower()
        args = split_args(parts[1]) if len(parts) > 1 else []
        for rop, rargs in expand(op, args, ln):
            items.append((pc, rop, rargs, ln, raw.strip()))
            pc += 4
    words = [encode(op, a, p, labels, ln) for p, op, a, ln, _ in items]
    return words, items, labels


def selftest():
    vec = [("add x3, x1, x2", 0x002081B3), ("sub x3, x1, x2", 0x402081B3), ("sra x3, x1, x2", 0x4020D1B3),
           ("addi x1, x0, 10", 0x00A00093), ("addi x1, x0, -1024", 0xC0000093), ("srai x1, x2, 3", 0x40315093),
           ("lw x5, 8(x2)", 0x00812283), ("sw x5, 12(x2)", 0x00512623),
           # LB/LH/LBU/LHU/SB/SH: encodings produced by GNU as (riscv64-unknown-elf-as -march=rv32i)
           ("lb x5, 8(x2)", 0x00810283), ("lh x5, 8(x2)", 0x00811283), ("lbu x5, 8(x2)", 0x00814283),
           ("lhu x5, 8(x2)", 0x00815283), ("sb x5, 12(x2)", 0x00510623), ("sh x5, 12(x2)", 0x00511623),
           ("lb x5, -1(x2)", 0xFFF10283), ("sb x5, -2048(x2)", 0x80510023), ("jalr x1, 4(x2)", 0x004100E7),
           ("lui x5, 0x12345", 0x123452B7), ("auipc x7, 0x80000", 0x80000397), ("andi x1, x2, 255", 0x0FF17093),
           ("beq x1, x2, 16", 0x00208863), ("blt x1, x2, 16", 0x0020C863), ("bgeu x1, x2, 16", 0x0020F863),
           ("jal x1, 0x800", 0x001000EF), ("li a0, 10", 0x00A00513), ("mv a0, a1", 0x00058513), ("ret", 0x00008067)]
    for src, exp in vec:
        w, _, _ = assemble(src)
        assert w[0] == exp, f"{src}: got {w[0]:08x} expected {exp:08x}"
    w, _, _ = assemble("start: j start")
    assert w[0] == 0x0000006F
    for v in (0x12345678, -1, 2048, 0x7FFFF800, 0x80000000, -2049, 0xFFFFF800):
        w, _, _ = assemble(f"li a0, {v}")
        # emulate lui/addi
        acc = 0
        for x in w:
            if x & 0x7F == 0x37: acc = x & 0xFFFFF000
            else:
                imm = x >> 20; imm = imm - 4096 if imm & 0x800 else imm
                acc = (acc + imm) & 0xFFFFFFFF
        assert acc == v & 0xFFFFFFFF, (v, hex(acc))
    print("rvasm selftest passed")


def main(argv):
    if '--selftest' in argv:
        return selftest()
    if len(argv) < 2:
        print(__doc__); return 1
    src = argv[1]
    out = argv[argv.index('-o') + 1] if '-o' in argv else src.rsplit('.', 1)[0] + '.hex'
    lst = argv[argv.index('-l') + 1] if '-l' in argv else None
    try:
        words, items, labels = assemble(open(src).read())
    except AsmError as e:
        print(f"{src}: {e}"); return 1
    with open(out, 'w', newline='\n') as f:
        f.write(''.join(f"{w:08x}\n" for w in words))
    if lst:
        inv = {}
        for k, v in labels.items(): inv.setdefault(v, []).append(k)
        with open(lst, 'w', newline='\n') as f:
            for (pc, op, a, ln, raw), w in zip(items, words):
                for l in inv.get(pc, []): f.write(f"{l}:\n")
                f.write(f"  {pc:04x}: {w:08x}   {raw}\n")
    print(f"{src}: {len(words)} instructions -> {out}")
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
