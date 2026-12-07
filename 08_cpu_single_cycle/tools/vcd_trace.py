#!/usr/bin/env python3
"""Cross-check a GTKWave VCD of the CPU against the Python reference simulator.

Usage (from the repo root):
    python 08_cpu_single_cycle/tools/vcd_trace.py 08_cpu_single_cycle/sim/cpu.vcd 08_cpu_single_cycle/tb/test_prog.hex [08_cpu_single_cycle/tb/test_prog.asm]

What it does
  1. Parses the VCD (scopes, $var, scalar and 'b' vector changes).
  2. Takes one row per rising clk edge while rst == 0. The signals are sampled
     1 ps BEFORE the edge, i.e. the values the CPU is committing at that edge.
  3. Prints a trace table (pc, instruction, next pc, register write, branch info).
  4. Runs 09_assembler_programs/tools/rvsim.py on the same hex file and compares
       - the pc / instruction / next-pc sequence,
       - every register write (rd and value),
       - the final value of every register.
  5. Prints how many branches were taken / not taken, and how many JAL / JALR ran.
Exit code 1 if anything does not match.
"""
import os
import re
import sys
from bisect import bisect_right

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '09_assembler_programs', 'tools'))
import rvsim  # noqa: E402


# ---------------------------------------------------------------- VCD parsing
def parse_vcd(path):
    """Return (names, changes).
    names   : dict  'scope.path.signal' -> vcd id code
    changes : dict  id code -> (list of times, list of value strings)
    Values are kept as strings ('0'/'1'/'x' for scalars, binary digits for vectors).
    """
    names, changes, scope = {}, {}, []
    time = 0
    in_defs = True
    with open(path) as f:
        toks = f.read().split()
    i = 0
    while i < len(toks):
        t = toks[i]
        if in_defs:
            if t == '$scope':
                scope.append(toks[i + 2])
            elif t == '$upscope':
                scope.pop()
            elif t == '$var':
                # $var <type> <size> <id> <name> [range] $end
                code, name = toks[i + 3], toks[i + 4]
                names['.'.join(scope + [name])] = code
                changes.setdefault(code, ([], []))
            elif t == '$enddefinitions':
                in_defs = False
            # skip to the matching $end for declaration commands
            if t.startswith('$') and t not in ('$enddefinitions',):
                while toks[i] != '$end':
                    i += 1
            elif t == '$enddefinitions':
                while toks[i] != '$end':
                    i += 1
            i += 1
            continue
        if t.startswith('#'):
            time = int(t[1:])
        elif t[0] == 'b':
            val, code = t[1:], toks[i + 1]
            i += 1
            changes[code][0].append(time)
            changes[code][1].append(val)
        elif t[0] in '01xXzZ' and len(t) > 1:
            changes[t[1:]][0].append(time)
            changes[t[1:]][1].append(t[0].lower())
        elif t.startswith('$'):
            # $dumpvars / $dumpall / $comment ... : just skip the keyword,
            # the value changes inside are handled by the branches above.
            if t == '$comment':
                while toks[i] != '$end':
                    i += 1
        i += 1
    return names, changes


def value_at(changes, code, t):
    """Value (string) of a signal at time t (last change at or before t)."""
    times, vals = changes[code]
    k = bisect_right(times, t) - 1
    return vals[k] if k >= 0 else 'x'


def to_int(s):
    """Binary string -> int, or None if it contains x/z."""
    if any(c in 'xXzZ' for c in s):
        return None
    return int(s, 2)


# ------------------------------------------------------------------- listing
def read_listing(path):
    """Map pc -> assembly text from lines like '  0054: 00108463   beq x1, x1, L1'."""
    txt = {}
    if not path:
        return txt
    for line in open(path):
        m = re.match(r'\s*([0-9a-fA-F]+):\s+([0-9a-fA-F]{8})\s+(.*\S)', line)
        if m:
            txt[int(m.group(1), 16)] = m.group(3)
    return txt


# ---------------------------------------------------------------------- main
def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 1
    vcd_path, hex_path = argv[1], argv[2]
    listing = read_listing(argv[3] if len(argv) > 3 else None)

    names, ch = parse_vcd(vcd_path)

    def sig(n):
        return names['Rv32iCpu_tb.' + n]

    clk, rst = sig('clk'), sig('rst')
    s_pc, s_instr = sig('dbg_pc'), sig('dbg_instr')
    s_rw, s_rd, s_wb = sig('dbg_reg_write'), sig('dbg_rd'), sig('dbg_wb')
    s_next, s_taken = sig('dut.next_pc'), sig('dut.branch_taken')

    # ---- one row per rising clk edge with rst == 0
    rows = []
    ctimes, cvals = ch[clk]
    for k in range(1, len(ctimes)):
        if cvals[k] == '1' and cvals[k - 1] == '0':
            te = ctimes[k]
            ts = te - 1                                  # 1 ps before the edge
            if value_at(ch, rst, ts) != '0':
                continue
            rows.append(dict(
                t=te,
                pc=to_int(value_at(ch, s_pc, ts)),
                instr=to_int(value_at(ch, s_instr, ts)),
                rw=value_at(ch, s_rw, ts) == '1',
                rd=to_int(value_at(ch, s_rd, ts)),
                wb=to_int(value_at(ch, s_wb, ts)),
                npc=to_int(value_at(ch, s_next, ts)),
                taken=value_at(ch, s_taken, ts) == '1'))

    # ---- reference model
    words = [int(l, 16) for l in open(hex_path).read().split()]
    trace = []
    regs, _, _, halt_pc, nsteps = rvsim.run(words, trace=trace)

    # ---- print the trace table
    print(f"{'cyc':>3} {'time(ps)':>8}  {'pc':>4}  {'instr':>8}  {'next':>4}  {'write-back':<16} note")
    for n, r in enumerate(rows):
        wr = f"x{r['rd']} <= {r['wb']:08x}" if r['rw'] and r['rd'] else ''
        op = r['instr'] & 0x7F
        note = ''
        if op == 0x63:
            note = 'branch TAKEN' if r['taken'] else 'branch not taken'
        elif op == 0x6F:
            note = 'jal'
        elif op == 0x67:
            note = 'jalr'
        asm = listing.get(r['pc'], '')
        print(f"{n:>3} {r['t']:>8}  {r['pc']:04x}  {r['instr']:08x}  {r['npc']:04x}  {wr:<16} {note:<17} {asm}")

    # ---- compare
    errors = 0

    def bad(msg):
        nonlocal errors
        errors += 1
        print("MISMATCH:", msg)

    if len(rows) < nsteps:
        bad(f"VCD has only {len(rows)} cycles but the simulator needs {nsteps}")
    for n, (pc, w, npc) in enumerate(trace):
        if n >= len(rows):
            break
        r = rows[n]
        if (r['pc'], r['instr'], r['npc']) != (pc, w, npc):
            bad(f"cycle {n}: rtl pc/instr/next = {r['pc']:x}/{r['instr']:08x}/{r['npc']:x}, "
                f"sim = {pc:x}/{w:08x}/{npc:x}")
    # after the halt instruction the CPU must just keep spinning on it
    for n in range(nsteps, len(rows)):
        r = rows[n]
        if r['pc'] != halt_pc or r['npc'] != halt_pc:
            bad(f"cycle {n}: expected the halt loop at {halt_pc:x}, got pc={r['pc']:x} next={r['npc']:x}")

    # register writes: replay the simulator one step at a time
    writes_checked = 0
    for n, (pc, w, npc) in enumerate(trace):
        if n >= len(rows):
            break
        r = rows[n]
        regs_after = rvsim.run(words, max_steps=n + 1)[0]
        op, rd = w & 0x7F, (w >> 7) & 31
        writes = op in (0x33, 0x13, 0x03, 0x6F, 0x67, 0x37, 0x17)
        if writes and rd != 0:
            writes_checked += 1
            if not (r['rw'] and r['rd'] == rd and r['wb'] == regs_after[rd]):
                bad(f"cycle {n}: expected write x{rd} <= {regs_after[rd]:08x}, rtl rw={r['rw']} "
                    f"rd={r['rd']} wb={r['wb'] if r['wb'] is None else format(r['wb'], '08x')}")
        elif not writes and r['rw']:
            bad(f"cycle {n}: rtl writes a register on a non-writing instruction {w:08x}")

    # final register values (xN wires, last value in the file)
    for i in range(32):
        code = names.get(f'Rv32iCpu_tb.x{i}')
        if code is None:
            bad(f"x{i} is not in the VCD (did cpu_tb.v lose the xN wires?)")
            continue
        v = to_int(ch[code][1][-1])
        if v is None:
            if regs[i] != 0:
                bad(f"x{i} is X in the VCD, sim says {regs[i]:08x}")
        elif v != regs[i]:
            bad(f"x{i}: rtl {v:08x}, sim {regs[i]:08x}")

    # statistics over the instructions that really ran (up to and incl. the first halt)
    taken = sum(1 for n, (pc, w, npc) in enumerate(trace) if w & 0x7F == 0x63 and npc != pc + 4)
    ntaken = sum(1 for n, (pc, w, npc) in enumerate(trace) if w & 0x7F == 0x63 and npc == pc + 4)
    jal = sum(1 for _, w, _ in trace if w & 0x7F == 0x6F)
    jalr = sum(1 for _, w, _ in trace if w & 0x7F == 0x67)
    for n, (pc, w, npc) in enumerate(trace[:len(rows)]):
        if w & 0x7F == 0x63 and rows[n]['taken'] != (npc != pc + 4):
            bad(f"cycle {n}: branch_taken={rows[n]['taken']} but sim says taken={npc != pc + 4}")

    print()
    print(f"{nsteps} instructions up to the halt loop at 0x{halt_pc:x}, {len(rows)} cycles traced")
    print(f"branches taken: {taken}, not taken: {ntaken}; JAL: {jal}, JALR: {jalr}")
    print(f"register writes checked: {writes_checked}; final registers checked: 32")
    if errors:
        print(f"RESULT: {errors} mismatch(es)")
        return 1
    print("RESULT: VCD matches the reference simulator")
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
