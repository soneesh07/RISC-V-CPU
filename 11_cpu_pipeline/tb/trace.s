# Part 14 Step 5: small program for the pipeline diagram (tb/trace_tb.v).
# One forwarding, one load-use stall, one taken branch (flush).
    addi x9, x0, 256         # 0x00
    addi x1, x0, 5           # 0x04
    add  x2, x1, x1          # 0x08  forwarding: x1 comes from EX/MEM       x2 = 10
    sw   x2, 0(x9)           # 0x0c  forwarding: x2 (store data) from EX/MEM
    lw   x3, 0(x9)           # 0x10                                          x3 = 10
    add  x4, x3, x3          # 0x14  load-use: 1 stall, then x3 from MEM/WB  x4 = 20
    bne  x4, x2, skip        # 0x18  taken (20 != 10): flush, 2-cycle penalty
    addi x5, x0, 1           # 0x1c  wrong path, flushed
    addi x6, x0, 2           # 0x20  wrong path, flushed
skip:
    addi x7, x0, 7           # 0x24                                          x7 = 7
halt:
    j halt                   # 0x28
    nop
    nop
