# Part 14 Step 4: branches and jumps. x31 and mem[256] are written only on a
# wrong path, so both must stay 0. Expected redirects: 12, load-use stalls: 2
    addi x31, x0, 0          # registers are not reset: clear the poison targets
    addi x15, x0, 0
    addi x9, x0, 256
    addi x1, x0, 5
    addi x2, x0, -1
    beq  x1, x1, t1          # taken (1)
    addi x31, x31, 1         # wrong path
    sw   x1, 0(x9)           # wrong path
t1: bne  x1, x1, bad         # not taken
    addi x3, x0, 3
    blt  x2, x1, t2          # taken, signed (2)
    addi x31, x31, 1
    sw   x1, 0(x9)
t2: bltu x2, x1, bad         # not taken, unsigned
    bge  x1, x2, t3          # taken (3)
    addi x31, x31, 1
    sw   x1, 0(x9)
t3: bgeu x2, x1, t4          # taken (4)
    addi x31, x31, 1
    sw   x1, 0(x9)
t4: addi x4, x0, 4           # backward loop: 3 redirects (5-7)
    addi x5, x0, 0
loop:
    addi x5, x5, 1
    addi x4, x4, -1
    bne  x4, x0, loop
    jal  x6, j1              # (8)
    addi x31, x31, 1
    sw   x1, 0(x9)
j1: addi x7, x6, 0           # reads the link register
    auipc x8, 0
    addi x8, x8, 20          # address of j2, produced just before jalr
    jalr x10, 0(x8)          # (9)
    addi x31, x31, 1
    sw   x1, 0(x9)
j2: sw   x1, 4(x9)           # mem[260] = 5
    lw   x11, 4(x9)
    beq  x11, x1, t5         # load then branch: 1 stall, taken (10)
    addi x31, x31, 1
    sw   x1, 0(x9)
t5: auipc x12, 0
    addi x12, x12, 28        # address of j3
    sw   x12, 8(x9)
    lw   x13, 8(x9)
    jalr x14, 0(x13)         # load then jalr: 1 stall (11)
    addi x31, x31, 1
    sw   x1, 0(x9)
j3: jal  x0, j4              # (12)
    jal  x15, bad            # wrong-path jump must not redirect or link
    sw   x1, 0(x9)
j4: addi x16, x0, 16
halt:
    j halt
bad:
    addi x31, x31, 1
    j halt
