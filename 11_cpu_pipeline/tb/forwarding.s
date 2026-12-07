# Part 14 Step 2: forwarding. No load-use pairs (Step 3).
    addi x1, x0, 5
    add  x2, x1, x1      # distance 1, both operands
    add  x3, x2, x1      # EX/MEM and MEM/WB together
    nop
    add  x4, x3, x2      # distance 2 and 3
    addi x5, x0, 1
    addi x5, x5, 1
    addi x5, x5, 1
    add  x6, x5, x0      # newest x5 wins
    addi x0, x0, 99
    add  x7, x0, x0      # x0 never forwarded (distance 1)
    add  x8, x0, x6      # distance 2
    addi x9, x0, 256
    addi x10, x0, 77
    sw   x10, 0(x9)      # forwarded address and store data
    addi x11, x0, 33
    nop
    sh   x11, 4(x9)      # store data at distance 2
    addi x12, x0, -1
    nop
    nop
    sb   x12, 8(x9)      # distance 3 (WB -> ID)
    lw   x13, 0(x9)
    nop
    add  x14, x13, x1    # loaded value from MEM/WB
    lui  x15, 0x12345
    addi x15, x15, 0x67
    auipc x16, 0
    addi x16, x16, 4
    addi x17, x0, 3
    beq  x17, x17, t1    # forwarded branch operands
    nop
    nop
    addi x18, x0, 111    # skipped
t1: addi x18, x0, 22
    jal  x19, t2
    nop
    nop
    addi x20, x0, 111    # skipped
t2: add  x20, x19, x0    # link value
    auipc x21, 0
    addi x21, x21, 24    # address of t3
    jalr x22, 0(x21)     # forwarded rs1
    nop
    nop
    addi x23, x0, 111    # skipped
t3: addi x23, x0, 44
halt:
    j halt
    nop
    nop
