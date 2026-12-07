# Walking-one on the LEDs.
# I/O block at 0x10000000: LED at +0, SWITCH at +4, CONSOLE at +8.
#   LED = 1, 2, 4, ... 0x80 (one store each), then LED = 0.
#   s1 = sum of the values written = 0xFF, s2 = LED read back before clearing = 0x80.
    lui  t0, 0x10000        # I/O base
    li   t1, 1              # pattern
    li   t2, 0x100          # stop when the pattern has moved out of the low byte
    li   s1, 0
loop:
    sw   t1, 0(t0)          # LED = pattern
    add  s1, s1, t1
    slli t1, t1, 1
    bne  t1, t2, loop
    lw   s2, 0(t0)          # read the LED register back (last pattern = 0x80)
    sw   x0, 0(t0)          # LEDs off
done:
    j    done
