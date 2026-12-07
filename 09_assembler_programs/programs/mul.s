# Shift-and-add multiplication subroutine (no M extension), called with jal/ret.
# s2 = 13 * 11 = 143,  s3 = 1234 * 567 = 699678.
    li   a0, 13
    li   a1, 11
    jal  ra, mul
    mv   s2, a0
    li   a0, 1234
    li   a1, 567
    call mul
    mv   s3, a0
done:
    j    done

# a0 = a0 * a1   (clobbers a1, t0, t1)
mul:
    li   t0, 0
mul_loop:
    beqz a1, mul_end
    andi t1, a1, 1
    beqz t1, mul_skip
    add  t0, t0, a0
mul_skip:
    slli a0, a0, 1
    srli a1, a1, 1
    j    mul_loop
mul_end:
    mv   a0, t0
    ret
