# Fibonacci: stores F(0)..F(10) at 0x200 and leaves F(10) = 55 in a0.
    li   t0, 0          # a = F(i)
    li   t1, 1          # b = F(i+1)
    li   t3, 0x200      # pointer
    li   t4, 0          # i
    li   t5, 11         # count
loop:
    sw   t0, 0(t3)
    addi t3, t3, 4
    add  t2, t0, t1
    mv   t0, t1
    mv   t1, t2
    addi t4, t4, 1
    blt  t4, t5, loop
    lw   a0, -4(t3)     # last stored value = F(10)
done:
    j    done
