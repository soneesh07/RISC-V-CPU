# Part 14 Step 3: load-use stalls. Expected stalls: A1 C1 D1 I2 J1 = 6
    addi x9, x0, 256
    addi x1, x0, 7
    sw   x1, 0(x9)         # mem[256] = 7
    addi x2, x0, 9
    sw   x2, 4(x9)         # mem[260] = 9
    sw   x9, 12(x9)        # mem[268] = 256 (a pointer)
    lw   x3, 0(x9)
    add  x4, x3, x3        # A: load-use rs1+rs2        -> 1 stall, x4 = 14
    lw   x5, 4(x9)
    nop
    add  x6, x5, x5        # B: one instruction between -> 0 stall, x6 = 18
    lw   x7, 0(x9)
    sw   x7, 8(x9)         # C: loaded value is store data -> 1 stall, mem[264] = 7
    lw   x12, 12(x9)
    lw   x13, 0(x12)       # D: loaded value is the address -> 1 stall, x13 = 7
    lw   x0, 0(x9)
    add  x16, x0, x0       # F: load into x0 -> 0 stall, x16 = 0
    lw   x17, 0(x9)
    lui  x18, 0x88         # G: lui bits look like rs1 = x17 -> 0 stall, x18 = 0x88000
    lw   x19, 12(x9)
    lw   x20, 0(x19)       # I: chain: address use -> 1 stall
    add  x21, x20, x20     #    and use of x20      -> 1 stall, x21 = 14
    lw   x22, 4(x9)
    sub  x23, x1, x22      # J: load-use on rs2 only -> 1 stall, x23 = -2
halt:
    j halt
    nop
    nop
