# Byte and halfword loads / stores: LB LBU LH LHU SB SH.
# The code stays below 0x600; the data it uses is at 0x600 and 0x700.
#
# Part 1: sign / zero extension.  mem[0x600] = 0x80F2A501 (bytes 01 A5 F2 80).
#   a0..a3 = lb  lanes 0..3   = 0x00000001 0xFFFFFFA5 0xFFFFFFF2 0xFFFFFF80
#   a4, a5 = lbu lanes 1, 3   = 0x000000A5 0x00000080
#   a6, a7 = lh  halves 0, 1  = 0xFFFFA501 0xFFFF80F2
#   s1, s2 = lhu halves 0, 1  = 0x0000A501 0x000080F2
# Part 2: stores change only the bytes they cover.  Word at 0x604, step by step
#   (each step is read back with lw and saved at 0x620, 0x624, 0x628, 0x62C):
#   sw 0x11223344 -> 0x11223344,  sb 0xAB at +1 -> 0x1122AB44,
#   sh 0xBEEF at +2 -> 0xBEEFAB44, sb 0x1234 at +0 (only 0x34) -> 0xBEEFAB34,
#   sh 0x7FFF at +0 -> 0xBEEF7FFF.
#   s3 = lw, s4 = lh (+0), s5 = lh (+2), s6 = lb (+3), and the words next to it
#   (0x600 -> s7, 0x608 -> s8) must not change.
# Part 3: string "Hello, RV32I!" at 0x700.
#   t1 = strlen (lbu loop) = 13, then a-z are upper-cased with sb ("HELLO, RV32I!"),
#   then the string is reversed in place with lbu / sb ("!I23VR ,OLLEH"),
#   s11 = sum of the bytes, s9 = first word of the result = 0x33324921.

    li   s0, 0x600

    # ---------------- part 1 ----------------
    li   t0, 0x80F2A501
    sw   t0, 0(s0)
    lb   a0, 0(s0)
    lb   a1, 1(s0)
    lb   a2, 2(s0)
    lb   a3, 3(s0)
    lbu  a4, 1(s0)
    lbu  a5, 3(s0)
    lh   a6, 0(s0)
    lh   a7, 2(s0)
    lhu  s1, 0(s0)
    lhu  s2, 2(s0)

    # ---------------- part 2 ----------------
    li   t0, 0xA5A5A5A5
    sw   t0, 8(s0)          # word after the one we change
    li   t0, 0x11223344
    sw   t0, 4(s0)
    lw   t2, 4(s0)
    sw   t2, 0x20(s0)
    li   t1, 0xAB
    sb   t1, 5(s0)
    lw   t2, 4(s0)
    sw   t2, 0x24(s0)
    li   t1, 0xBEEF
    sh   t1, 6(s0)
    lw   t2, 4(s0)
    sw   t2, 0x28(s0)
    li   t1, 0x1234
    sb   t1, 4(s0)          # only the low byte (0x34) is stored
    lw   t2, 4(s0)
    sw   t2, 0x2C(s0)
    li   t1, 0x7FFF
    sh   t1, 4(s0)
    lw   s3, 4(s0)
    lh   s4, 4(s0)
    lh   s5, 6(s0)
    lb   s6, 7(s0)
    lw   s7, 0(s0)
    lw   s8, 8(s0)

    # ---------------- part 3 ----------------
    li   t6, 0x700          # string base
    li   t0, 0x6C6C6548     # "Hell"
    sw   t0, 0(t6)
    li   t0, 0x52202C6F     # "o, R"
    sw   t0, 4(t6)
    li   t0, 0x49323356     # "V32I"
    sw   t0, 8(t6)
    li   t0, 0x00000021     # "!" and the terminating 0
    sw   t0, 12(t6)

    li   t1, 0              # strlen
len_loop:
    add  t2, t6, t1
    lbu  t3, 0(t2)
    beqz t3, len_done
    addi t1, t1, 1
    j    len_loop
len_done:

    li   t0, 0              # upper-case: 'a'..'z' -> subtract 32
up_loop:
    bge  t0, t1, up_done
    add  t2, t6, t0
    lbu  t3, 0(t2)
    li   t4, 97             # 'a'
    blt  t3, t4, up_next
    li   t4, 122            # 'z'
    blt  t4, t3, up_next
    addi t3, t3, -32
    sb   t3, 0(t2)
up_next:
    addi t0, t0, 1
    j    up_loop
up_done:

    li   t0, 0              # reverse in place
    addi t5, t1, -1
rev_loop:
    bge  t0, t5, rev_done
    add  t2, t6, t0
    add  t4, t6, t5
    lbu  t3, 0(t2)
    lbu  s10, 0(t4)
    sb   s10, 0(t2)
    sb   t3, 0(t4)
    addi t0, t0, 1
    addi t5, t5, -1
    j    rev_loop
rev_done:

    li   t0, 0              # sum of the bytes
    li   s11, 0
sum_loop:
    bge  t0, t1, sum_done
    add  t2, t6, t0
    lbu  t3, 0(t2)
    add  s11, s11, t3
    addi t0, t0, 1
    j    sum_loop
sum_done:
    lw   s9, 0(t6)          # first word of "!I23VR ,OLLEH"
done:
    j    done
