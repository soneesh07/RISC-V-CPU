# Read the switches until they read 0. For every non-zero value:
#   LED = switches + 1, and the value is added to s1.
# With the switch values 0x03, 0xA5, 0x0F, 0x00 (the testbench and the Unicorn
# oracle both feed the nth read the nth value):
#   LED log = 0x04, 0xA6, 0x10, then 0;  s1 = 0xB7;  s2 = LED read back = 0x10
    lui  t0, 0x10000
    li   s1, 0
loop:
    lw   t1, 4(t0)          # SWITCH
    beqz t1, finish
    add  s1, s1, t1
    addi t2, t1, 1
    sw   t2, 0(t0)          # LED = switches + 1
    j    loop
finish:
    lw   s2, 0(t0)          # last LED value
    sw   x0, 0(t0)
done:
    j    done
