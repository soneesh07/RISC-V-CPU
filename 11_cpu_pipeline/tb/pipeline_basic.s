# Part 14 Step 1 test program: NO hazard handling is needed.
# Every instruction that uses a result is at least 4 instructions after the
# one that produced it (3 nops in between), so the pipeline needs neither
# forwarding nor stalls. No taken branches; the only jumps are JAL to a label
# with nops after it (a wrong-path instruction would be a harmless nop) and the
# final halt loop.

    # ---- ALU, register-register ----
    addi x1, x0, 10
    addi x2, x0, 20
    addi x9, x0, -16
    nop
    nop
    nop
    add  x3, x1, x2          # 30
    sub  x4, x2, x1          # 10
    and  x5, x1, x2          # 0
    or   x6, x1, x2          # 30
    xor  x7, x1, x2          # 30
    slli x8, x1, 2           # 40
    srai x10, x9, 2          # -4
    srli x11, x9, 28         # 15
    slt  x12, x9, x1         # 1
    sltu x13, x9, x1         # 0
    addi x0, x0, 5           # write to x0 must be ignored
    nop
    nop
    nop
    add  x28, x0, x1         # 10 (x0 still 0)
    lui  x14, 0x12345        # 0x12345000
    auipc x15, 1             # pc + 0x1000
    addi x19, x0, -2         # 0xfffffffe
    nop
    nop
    nop

    # ---- stores ----
    sw   x3,  0x100(x0)      # mem[0x100] = 30
    sw   x14, 0x104(x0)      # mem[0x104] = 0x12345000
    sb   x19, 0x108(x0)      # byte 0xfe
    sh   x19, 0x10a(x0)      # half 0xfffe
    nop
    nop
    nop

    # ---- loads ----
    lw   x16, 0x100(x0)      # 30
    lw   x17, 0x104(x0)      # 0x12345000
    lw   x20, 0x108(x0)      # 0xfffe00fe
    lb   x21, 0x108(x0)      # 0xfffffffe
    lbu  x22, 0x108(x0)      # 0xfe
    lh   x23, 0x10a(x0)      # 0xfffffffe
    lhu  x24, 0x10a(x0)      # 0xfffe
    nop
    nop
    nop

    # ---- store of a loaded value, then reload ----
    sw   x16, 0x10c(x0)      # 30
    nop
    nop
    nop
    lw   x26, 0x10c(x0)      # 30
    nop
    nop
    nop

    # ---- JAL: link value and redirect ----
    jal  x25, target         # x25 = address of the next instruction
    nop
    nop
target:
    addi x27, x0, 77
    nop
    nop
    nop
halt:
    jal  x0, halt
