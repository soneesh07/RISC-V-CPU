#!/usr/bin/env python3
"""Independent check of a program with GNU as + the Unicorn CPU emulator.

Usage (Linux / WSL, from the repo root):
    python 09_assembler_programs/tools/oracle_check.py 09_assembler_programs/programs/byte_ops.s [more.s ...]

For every program it
  1. assembles it with GNU  riscv64-unknown-elf-as -march=rv32i -mabi=ilp32, links it at
     address 0 (that resolves the 'call' pseudo-instruction, which the linker relaxes to a
     single jal) and checks that the machine code is identical to what rvasm.py produces,
  2. runs the GNU-assembled code in Unicorn (a real RISC-V emulator, so it is an oracle
     that shares no code with rvsim.py or the RTL) until the 'done' label,
  3. compares all 32 registers and every data byte with rvsim.py,
  4. prints the final registers and non-zero memory words.
Exit code 1 on any difference.

Needs:  apt-get install binutils-riscv64-unknown-elf   (as, ld, objcopy, nm)   and   pip install unicorn
Unicorn has one address space, so code and data must not overlap: the data used by
the programs is at 0x200 and above, code below that (byte_ops: code < 0x600).
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rvasm  # noqa: E402
import rvsim  # noqa: E402
from unicorn import Uc, UC_ARCH_RISCV, UC_MODE_RISCV32, UC_HOOK_CODE  # noqa: E402
from unicorn import riscv_const as rc  # noqa: E402

TOOL = 'riscv64-unknown-elf-'
MEM_SIZE = 0x2000


def gnu_assemble(src):
    """Return (words, symbols) from GNU as."""
    with tempfile.TemporaryDirectory() as d:
        obj, elf, binf = (os.path.join(d, n) for n in ('p.o', 'p.elf', 'p.bin'))
        subprocess.run([TOOL + 'as', '-march=rv32i', '-mabi=ilp32', src, '-o', obj], check=True)
        subprocess.run([TOOL + 'ld', '-m', 'elf32lriscv', '-Ttext=0', '-e', '0', '-o', elf, obj], check=True)
        subprocess.run([TOOL + 'objcopy', '-O', 'binary', '-j', '.text', elf, binf], check=True)
        nm = subprocess.run([TOOL + 'nm', elf], check=True, capture_output=True, text=True).stdout
        data = open(binf, 'rb').read()
    words = [int.from_bytes(data[i:i + 4], 'little') for i in range(0, len(data), 4)]
    syms = {l.split()[2]: int(l.split()[0], 16) for l in nm.splitlines() if len(l.split()) == 3}
    return words, syms


def unicorn_run(words, done_pc):
    """Run in Unicorn until pc == done_pc. Return (regs, memory bytes, executed instructions)."""
    uc = Uc(UC_ARCH_RISCV, UC_MODE_RISCV32)
    uc.mem_map(0, MEM_SIZE)
    uc.mem_write(0, b''.join(w.to_bytes(4, 'little') for w in words))
    count = [0]
    uc.hook_add(UC_HOOK_CODE, lambda u, a, s, ud: count.__setitem__(0, count[0] + 1))
    uc.emu_start(0, done_pc, count=200000)
    regs = [uc.reg_read(getattr(rc, f'UC_RISCV_REG_X{i}')) for i in range(32)]
    return regs, bytes(uc.mem_read(0, MEM_SIZE)), count[0]


def oracle(src):
    """Everything the oracle knows about program src (a dict), or raises AssertionError."""
    gwords, syms = gnu_assemble(src)
    mine, _, _ = rvasm.assemble(open(src).read())
    assert gwords == mine, f"{src}: rvasm.py and GNU as produce different machine code"
    done = syms['done']
    regs, mem, n = unicorn_run(gwords, done)
    return dict(words=gwords, done=done, regs=regs, mem=mem, executed=n, code_end=4 * len(gwords))


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 1
    bad = 0
    for src in argv[1:]:
        o = oracle(src)
        sim_regs, rd32, simmem, pc, steps = rvsim.run(o['words'])
        errs = []
        if o['regs'] != sim_regs:
            errs += [f"x{i}: unicorn {o['regs'][i]:08x} rvsim {sim_regs[i]:08x}" for i in range(32) if o['regs'][i] != sim_regs[i]]
        if pc != o['done']:
            errs.append(f"halt pc: unicorn 0x{o['done']:x} rvsim 0x{pc:x}")
        # rvsim counts the first execution of the halt instruction too
        if steps != o['executed'] + 1:
            errs.append(f"instruction count: unicorn {o['executed'] + 1} (incl. halt) rvsim {steps}")
        for a in range(o['code_end'], MEM_SIZE):
            if o['mem'][a] != simmem.get(a, 0):
                errs.append(f"mem[0x{a:x}]: unicorn {o['mem'][a]:02x} rvsim {simmem.get(a, 0):02x}")
        print(f"{src}: {len(o['words'])} instructions, GNU as == rvasm, halt at 0x{o['done']:x} "
              f"after {o['executed'] + 1} instructions: " + ("unicorn == rvsim" if not errs else f"{len(errs)} DIFFERENCES"))
        for e in errs[:20]:
            print("   ", e)
        bad += bool(errs)
        print("  registers:", ' '.join(f"x{i}={o['regs'][i]:08x}" for i in range(32) if o['regs'][i]))
        words = sorted({a & ~3 for a in range(o['code_end'], MEM_SIZE) if o['mem'][a]})
        print("  memory:   ", ' '.join(f"[{a:#x}]={int.from_bytes(o['mem'][a:a + 4], 'little'):08x}" for a in words))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
