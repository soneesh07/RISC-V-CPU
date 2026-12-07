  0000: 00500013   addi x0, x0, 5
  0004: 00a00093   addi x1, x0, 10
  0008: 01400113   addi x2, x0, 20
  000c: 002081b3   add x3, x1, x2
  0010: 40110233   sub x4, x2, x1
  0014: 0020f2b3   and x5, x1, x2
  0018: 0020e333   or x6, x1, x2
  001c: 0020c3b3   xor x7, x1, x2
  0020: 00309413   slli x8, x1, 3
  0024: 00245493   srli x9, x8, 2
  0028: ff000513   addi x10, x0, -16
  002c: 40255593   srai x11, x10, 2
  0030: 00152633   slt x12, x10, x1
  0034: 001536b3   sltu x13, x10, x1
  0038: 12345737   lui x14, 74565
  003c: 00001797   auipc x15, 1
  0040: 10000813   addi x16, x0, 256
  0044: 00382023   sw x3, 0, x16
  0048: 00e82223   sw x14, 4, x16
  004c: 00082883   lw x17, 0, x16
  0050: 00482903   lw x18, 4, x16
  0054: 00108463   beq x1, x1, L1
  0058: 06300993   addi x19, x0, 99
L1:
  005c: 00209463   bne x1, x2, L2
  0060: 06300993   addi x19, x0, 99
L2:
  0064: 00154463   blt x10, x1, L3
  0068: 06300993   addi x19, x0, 99
L3:
  006c: 00a0d463   bge x1, x10, L4
  0070: 06300993   addi x19, x0, 99
L4:
  0074: 00a0e463   bltu x1, x10, L5
  0078: 06300993   addi x19, x0, 99
L5:
  007c: 00157463   bgeu x10, x1, L6
  0080: 06300993   addi x19, x0, 99
L6:
  0084: 00208463   beq x1, x2, Lx
  0088: 00700a13   addi x20, x0, 7
Lx:
  008c: 00109463   bne x1, x1, Ly
  0090: 00800a93   addi x21, x0, 8
Ly:
  0094: 00800b6f   jal x22, Lj
  0098: 06300993   addi x19, x0, 99
Lj:
  009c: 00500b93   addi x23, x0, 5
  00a0: 0ac00c13   addi x24, x0, @Ljr
  00a4: 000c0ce7   jalr x25, 0, x24
  00a8: 06300993   addi x19, x0, 99
Ljr:
  00ac: 02a00d13   addi x26, x0, 42
  00b0: 0bd00d93   addi x27, x0, @Ljr2+1
  00b4: 000d8e67   jalr x28, 0, x27
  00b8: 06300993   addi x19, x0, 99
Ljr2:
  00bc: 04d00e93   addi x29, x0, 77
  00c0: 00500f13   addi x30, x0, 5
  00c4: 00000f93   addi x31, x0, 0
Lloop:
  00c8: 01ef8fb3   add x31, x31, x30
  00cc: ffff0f13   addi x30, x30, -1
  00d0: fe0f1ce3   bne x30, x0, Lloop
Lend:
  00d4: 0000006f   jal x0, Lend
