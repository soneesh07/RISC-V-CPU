#!/usr/bin/env python3
"""Turn an assembler listing into a GTKWave translate-filter file.

Usage (from the repo root):
    python 08_cpu_single_cycle/tools/mkfilter.py 08_cpu_single_cycle/tb/test_prog.asm 08_cpu_single_cycle/waves/test_prog_filter.txt

The listing has lines like
      0054: 00108463   beq x1, x1, L1
Each one becomes a filter line "00108463 beq x1, x1, L1". When the filter is
attached to the instruction signal, GTKWave shows the assembly text instead of
the raw hex word. Identical words (e.g. several 'addi x19, x0, 99') appear once.
"""
import re
import sys


def main(argv):
    if len(argv) != 3:
        print(__doc__)
        return 1
    seen = {}
    for line in open(argv[1]):
        m = re.match(r'\s*[0-9a-fA-F]+:\s+([0-9a-fA-F]{8})\s+(.*\S)', line)
        if m:
            seen.setdefault(m.group(1).lower(), m.group(2))
    with open(argv[2], 'w', newline='\n') as f:
        for word, text in seen.items():
            f.write(f"{word} {text}\n")
    print(f"{argv[1]}: {len(seen)} distinct instruction words -> {argv[2]}")
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
