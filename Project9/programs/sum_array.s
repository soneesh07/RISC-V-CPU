# Sum and maximum of {3, -1, 4, 1, 5, 9, 2, 6} stored at 0x300.
# Result: a0 = sum = 29, a1 = max = 9.
    li   t3, 0x300
    li   t0, 3
    sw   t0, 0(t3)
    li   t0, -1
    sw   t0, 4(t3)
    li   t0, 4
    sw   t0, 8(t3)
    li   t0, 1
    sw   t0, 12(t3)
    li   t0, 5
    sw   t0, 16(t3)
    li   t0, 9
    sw   t0, 20(t3)
    li   t0, 2
    sw   t0, 24(t3)
    li   t0, 6
    sw   t0, 28(t3)

    li   t4, 8          # n
    li   t0, 0          # i
    li   a0, 0          # sum
    lw   a1, 0(t3)      # max = a[0]
loop:
    slli t1, t0, 2
    add  t1, t1, t3
    lw   t2, 0(t1)
    add  a0, a0, t2
    bge  a1, t2, skip   # max >= a[i]
    mv   a1, t2
skip:
    addi t0, t0, 1
    blt  t0, t4, loop
done:
    j    done
