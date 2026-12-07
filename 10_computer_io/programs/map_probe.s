# Probes the memory map from software. Switch script: 0x11, 0x22.
#   RAM   0x600                  works
#   LED   0x10000000             write, read back
#   SWITCH 0x10000004            reads the script (0x11, then 0x22); a store to it is ignored
#   CONSOLE 0x10000008, unused 0x1000000C   read 0; a store to the unused one is ignored
#   byte / halfword access to the LED register: stores ignored, loads give 0
#   unmapped 0x1600 (RAM address + 0x1000), 0x10000010 (just past I/O),
#   0x10000600 (I/O base + RAM offset), 0x80000600: loads give 0, stores are ignored,
#   and none of them changes RAM at 0x600 (no aliasing)
    lui  t0, 0x10000        # I/O base
    li   s0, 0x600          # RAM address used below

    li   t1, 0x12345678
    sw   t1, 0(s0)
    lw   s1, 0(s0)          # s1 = 0x12345678

    li   t1, 0xA5
    sw   t1, 0(t0)
    lw   s2, 0(t0)          # s2 = 0xA5 (LED readback)

    lw   s3, 4(t0)          # s3 = 0x11 (first switch value)
    li   t1, 0xFFFF
    sw   t1, 4(t0)          # ignored: SWITCH is read only
    lw   s4, 4(t0)          # s4 = 0x22 (second switch value, not 0xFFFF)

    lw   s5, 8(t0)          # CONSOLE reads 0
    lw   s6, 12(t0)         # unused register reads 0
    sw   t1, 12(t0)         # ignored
    lw   s7, 12(t0)         # 0

    li   t1, 0x77
    sb   t1, 0(t0)          # ignored: I/O registers take word access only
    sh   t1, 0(t0)          # ignored
    lb   s8, 0(t0)          # 0 (not a word access)
    lhu  s9, 0(t0)          # 0
    lw   s10, 0(t0)         # LED is still 0xA5

    li   t1, 0xDEADBEEF
    lui  t2, 1
    addi t2, t2, 0x600      # t2 = 0x1600, just above RAM; would alias RAM 0x600 if it wrapped
    sw   t1, 0(t2)          # ignored
    lw   s11, 0(t2)         # 0
    addi t3, t0, 16         # 0x10000010, just past the I/O block
    sw   t1, 0(t3)
    lw   t4, 0(t3)          # 0
    addi t3, t0, 0x600      # 0x10000600
    sw   t1, 0(t3)
    lw   t5, 0(t3)          # 0
    lui  t3, 0x80000
    addi t3, t3, 0x600      # 0x80000600
    sw   t1, 0(t3)
    lw   t6, 0(t3)          # 0
    lw   t3, 0(s0)          # RAM 0x600 is still 0x12345678
done:
    j    done
