# Bubble sort (signed, ascending) of {5, -2, 9, 1, 7, -3, 8, 0} at 0x400.
# Result in memory: -3 -2 0 1 5 7 8 9
    li   t3, 0x400
    li   t0, 5
    sw   t0, 0(t3)
    li   t0, -2
    sw   t0, 4(t3)
    li   t0, 9
    sw   t0, 8(t3)
    li   t0, 1
    sw   t0, 12(t3)
    li   t0, 7
    sw   t0, 16(t3)
    li   t0, -3
    sw   t0, 20(t3)
    li   t0, 8
    sw   t0, 24(t3)
    sw   x0, 28(t3)

    li   s0, 7          # pairs to compare in this pass
outer:
    beqz s0, done
    li   t0, 0          # j
    mv   t4, t3         # pointer to a[j]
inner:
    lw   t1, 0(t4)
    lw   t2, 4(t4)
    ble  t1, t2, noswap # a[j] <= a[j+1]
    sw   t2, 0(t4)
    sw   t1, 4(t4)
noswap:
    addi t4, t4, 4
    addi t0, t0, 1
    blt  t0, s0, inner
    addi s0, s0, -1
    j    outer
done:
    j    done
