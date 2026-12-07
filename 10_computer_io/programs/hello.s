# Print "Hello, RV32I!\n" through the CONSOLE register (I/O base + 8).
# The string is built in RAM at 0x700 (4 words), then read with LBU until the 0 byte.
#   s1 = length of the string = 14
    li   s0, 0x700
    li   t0, 0x6C6C6548     # "Hell"
    sw   t0, 0(s0)
    li   t0, 0x52202C6F     # "o, R"
    sw   t0, 4(s0)
    li   t0, 0x49323356     # "V32I"
    sw   t0, 8(s0)
    li   t0, 0x00000A21     # "!", newline, then the terminating 0
    sw   t0, 12(s0)

    lui  t0, 0x10000        # I/O base
    li   t1, 0              # index
loop:
    add  t2, s0, t1
    lbu  t3, 0(t2)
    beqz t3, finish
    sw   t3, 8(t0)          # CONSOLE = character
    addi t1, t1, 1
    j    loop
finish:
    mv   s1, t1
done:
    j    done
