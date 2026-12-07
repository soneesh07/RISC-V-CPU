#!/usr/bin/env python3
"""Independent check of a 10_computer_io program: GNU as + Unicorn with the memory map.

Usage (Linux / WSL, from the repo root):
    python 10_computer_io/tools/soc_oracle.py 10_computer_io/programs/map_probe.s 0x11,0x22

The second argument is the switch script: the nth word read of the SWITCH register
returns the nth value (the last value repeats when the script runs out).

It assembles the program with GNU as (and checks that rvasm.py makes the same code),
runs it in the Unicorn RISC-V emulator and models the memory map written from the
10_computer_io spec (not from the Verilog):
    0x00000000-0x00000FFF  RAM (the code is in the same space here, below the data)
    0x10000000  LED      word write / read
    0x10000004  SWITCH   word read (script), writes ignored
    0x10000008  CONSOLE  word write -> character, reads 0
    0x1000000C  unused   reads 0, writes ignored
    byte / halfword access to the I/O block: ignored (stores) / 0 (loads)
    everything else: reads 0, writes ignored
and prints the final registers, the RAM words, and the log of I/O writes.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '09_assembler_programs', 'tools'))
import oracle_check as oc  # noqa: E402
import rvasm  # noqa: E402
from unicorn import Uc, UC_ARCH_RISCV, UC_MODE_RISCV32, UC_HOOK_CODE  # noqa: E402
from unicorn import riscv_const as rc  # noqa: E402

IO_BASE = 0x10000000
RAM_SIZE = 0x1000
M = 0xFFFFFFFF


def run(src, script):
    """Run program src; return a dict with regs, ram bytes, io log, led, executed, done pc."""
    gwords, syms = oc.gnu_assemble(src)
    mine, _, _ = rvasm.assemble(open(src).read())
    assert gwords == mine, f"{src}: rvasm.py and GNU as produce different machine code"
    done = syms['done']

    state = {'led': 0, 'reads': 0, 'log': []}

    def io_read(uc, off, size, ud):
        if off >= 0x10 or size != 4:              # outside the 16-byte block / not a word
            return 0
        reg = off >> 2
        if reg == 0:
            return state['led']
        if reg == 1:
            v = script[min(state['reads'], len(script) - 1)]
            state['reads'] += 1
            return v
        return 0                                  # CONSOLE and the unused register

    def io_write(uc, off, size, value, ud):
        if off >= 0x10 or size != 4:
            return
        reg = off >> 2
        if reg == 0:
            state['led'] = value & M
            state['log'].append(('LED', value & M))
        elif reg == 2:
            state['log'].append(('CON', value & 0xFF))

    uc = Uc(UC_ARCH_RISCV, UC_MODE_RISCV32)
    uc.mem_map(0, RAM_SIZE)
    uc.mem_write(0, b''.join(w.to_bytes(4, 'little') for w in gwords))
    uc.mmio_map(IO_BASE, 0x1000, io_read, None, io_write, None)
    # pages the programs probe that are unmapped in the computer: reads 0, writes ignored
    for base in (0x1000, 0x80000000):
        uc.mmio_map(base, 0x1000, lambda uc, off, size, ud: 0, None, lambda uc, off, size, v, ud: None, None)
    count = [0]
    uc.hook_add(UC_HOOK_CODE, lambda u, a, s, ud: count.__setitem__(0, count[0] + 1))
    uc.emu_start(0, done, count=200000)
    regs = [uc.reg_read(getattr(rc, f'UC_RISCV_REG_X{i}')) for i in range(32)]
    ram = bytes(uc.mem_read(0, RAM_SIZE))
    return dict(words=gwords, done=done, regs=regs, ram=ram, log=state['log'], led=state['led'],
                switch_reads=state['reads'], executed=count[0] + 1, code_end=4 * len(gwords))


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 1
    script = [int(x, 0) for x in argv[2].split(',')]
    o = run(argv[1], script)
    print(f"{argv[1]}: {len(o['words'])} instructions, GNU as == rvasm, halt at 0x{o['done']:x} "
          f"after {o['executed']} instructions")
    print("registers:", ' '.join(f"x{i}={o['regs'][i]:08x}" for i in range(32) if o['regs'][i]))
    words = sorted({a & ~3 for a in range(o['code_end'], RAM_SIZE) if o['ram'][a]})
    print("ram:      ", ' '.join(f"[{a:#x}]={int.from_bytes(o['ram'][a:a + 4], 'little'):08x}" for a in words))
    print("led:      ", f"{o['led']:08x}", " switch reads:", o['switch_reads'])
    print("io log:   ", ' '.join(f"{k}:{v:x}" for k, v in o['log']))
    chars = ''.join(chr(v) for k, v in o['log'] if k == 'CON')
    if chars:
        print("console:  ", repr(chars))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
