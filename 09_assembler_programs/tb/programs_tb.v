`timescale 1ns/1ps
// Runs five programs (fib, sum_array, mul, bubble_sort, byte_ops), each embedded below as machine
// code with its assembly in the comments, on five Rv32iCpu instances in
// parallel. Every committed register write is recorded in a shadow register file; at the
// end all 32 registers, the data-memory words and the final PC are compared with the
// expected values (checked independently: Fibonacci, sum/max, multiplication, sorting,
// byte/halfword loads and stores). The expected values were computed with an
// external RISC-V reference (an emulator running the same machine code) and typed into this
// testbench; they are not produced by the RTL.
module Programs_tb;

    reg clk = 0;
    reg rst = 1;
    wire [31:0] pc0, instr0, wb0;
    wire        rw0;
    wire [4:0]  rd0;
    Rv32iCpu cpu0(
        .clk(clk), .rst(rst), .dbg_pc(pc0), .dbg_instr(instr0),
        .dbg_reg_write(rw0), .dbg_rd(rd0), .dbg_wb(wb0));
    // Program 'fib' (14 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        cpu0.imem.mem[0] = 32'h00000293;  // 0x00: addi x5, x0, 0
        cpu0.imem.mem[1] = 32'h00100313;  // 0x04: addi x6, x0, 1
        cpu0.imem.mem[2] = 32'h20000e13;  // 0x08: addi x28, x0, 512
        cpu0.imem.mem[3] = 32'h00000e93;  // 0x0c: addi x29, x0, 0
        cpu0.imem.mem[4] = 32'h00b00f13;  // 0x10: addi x30, x0, 11
        cpu0.imem.mem[5] = 32'h005e2023;  // 0x14: sw x5, 0(x28)
        cpu0.imem.mem[6] = 32'h004e0e13;  // 0x18: addi x28, x28, 4
        cpu0.imem.mem[7] = 32'h006283b3;  // 0x1c: add x7, x5, x6
        cpu0.imem.mem[8] = 32'h00030293;  // 0x20: addi x5, x6, 0
        cpu0.imem.mem[9] = 32'h00038313;  // 0x24: addi x6, x7, 0
        cpu0.imem.mem[10] = 32'h001e8e93;  // 0x28: addi x29, x29, 1
        cpu0.imem.mem[11] = 32'hffeec4e3;  // 0x2c: blt x29, x30, -24  # -> 0x14
        cpu0.imem.mem[12] = 32'hffce2503;  // 0x30: lw x10, -4(x28)
        cpu0.imem.mem[13] = 32'h0000006f;  // 0x34: jal x0, 0  # -> 0x34
    end
    wire [31:0] pc1, instr1, wb1;
    wire        rw1;
    wire [4:0]  rd1;
    Rv32iCpu cpu1(
        .clk(clk), .rst(rst), .dbg_pc(pc1), .dbg_instr(instr1),
        .dbg_reg_write(rw1), .dbg_rd(rd1), .dbg_wb(wb1));
    // Program 'sum_array' (30 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        cpu1.imem.mem[0] = 32'h30000e13;  // 0x00: addi x28, x0, 768
        cpu1.imem.mem[1] = 32'h00300293;  // 0x04: addi x5, x0, 3
        cpu1.imem.mem[2] = 32'h005e2023;  // 0x08: sw x5, 0(x28)
        cpu1.imem.mem[3] = 32'hfff00293;  // 0x0c: addi x5, x0, -1
        cpu1.imem.mem[4] = 32'h005e2223;  // 0x10: sw x5, 4(x28)
        cpu1.imem.mem[5] = 32'h00400293;  // 0x14: addi x5, x0, 4
        cpu1.imem.mem[6] = 32'h005e2423;  // 0x18: sw x5, 8(x28)
        cpu1.imem.mem[7] = 32'h00100293;  // 0x1c: addi x5, x0, 1
        cpu1.imem.mem[8] = 32'h005e2623;  // 0x20: sw x5, 12(x28)
        cpu1.imem.mem[9] = 32'h00500293;  // 0x24: addi x5, x0, 5
        cpu1.imem.mem[10] = 32'h005e2823;  // 0x28: sw x5, 16(x28)
        cpu1.imem.mem[11] = 32'h00900293;  // 0x2c: addi x5, x0, 9
        cpu1.imem.mem[12] = 32'h005e2a23;  // 0x30: sw x5, 20(x28)
        cpu1.imem.mem[13] = 32'h00200293;  // 0x34: addi x5, x0, 2
        cpu1.imem.mem[14] = 32'h005e2c23;  // 0x38: sw x5, 24(x28)
        cpu1.imem.mem[15] = 32'h00600293;  // 0x3c: addi x5, x0, 6
        cpu1.imem.mem[16] = 32'h005e2e23;  // 0x40: sw x5, 28(x28)
        cpu1.imem.mem[17] = 32'h00800e93;  // 0x44: addi x29, x0, 8
        cpu1.imem.mem[18] = 32'h00000293;  // 0x48: addi x5, x0, 0
        cpu1.imem.mem[19] = 32'h00000513;  // 0x4c: addi x10, x0, 0
        cpu1.imem.mem[20] = 32'h000e2583;  // 0x50: lw x11, 0(x28)
        cpu1.imem.mem[21] = 32'h00229313;  // 0x54: slli x6, x5, 2
        cpu1.imem.mem[22] = 32'h01c30333;  // 0x58: add x6, x6, x28
        cpu1.imem.mem[23] = 32'h00032383;  // 0x5c: lw x7, 0(x6)
        cpu1.imem.mem[24] = 32'h00750533;  // 0x60: add x10, x10, x7
        cpu1.imem.mem[25] = 32'h0075d463;  // 0x64: bge x11, x7, 8  # -> 0x6c
        cpu1.imem.mem[26] = 32'h00038593;  // 0x68: addi x11, x7, 0
        cpu1.imem.mem[27] = 32'h00128293;  // 0x6c: addi x5, x5, 1
        cpu1.imem.mem[28] = 32'hffd2c2e3;  // 0x70: blt x5, x29, -28  # -> 0x54
        cpu1.imem.mem[29] = 32'h0000006f;  // 0x74: jal x0, 0  # -> 0x74
    end
    wire [31:0] pc2, instr2, wb2;
    wire        rw2;
    wire [4:0]  rd2;
    Rv32iCpu cpu2(
        .clk(clk), .rst(rst), .dbg_pc(pc2), .dbg_instr(instr2),
        .dbg_reg_write(rw2), .dbg_rd(rd2), .dbg_wb(wb2));
    // Program 'mul' (19 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        cpu2.imem.mem[0] = 32'h00d00513;  // 0x00: addi x10, x0, 13
        cpu2.imem.mem[1] = 32'h00b00593;  // 0x04: addi x11, x0, 11
        cpu2.imem.mem[2] = 32'h01c000ef;  // 0x08: jal x1, 28  # -> 0x24
        cpu2.imem.mem[3] = 32'h00050913;  // 0x0c: addi x18, x10, 0
        cpu2.imem.mem[4] = 32'h4d200513;  // 0x10: addi x10, x0, 1234
        cpu2.imem.mem[5] = 32'h23700593;  // 0x14: addi x11, x0, 567
        cpu2.imem.mem[6] = 32'h00c000ef;  // 0x18: jal x1, 12  # -> 0x24
        cpu2.imem.mem[7] = 32'h00050993;  // 0x1c: addi x19, x10, 0
        cpu2.imem.mem[8] = 32'h0000006f;  // 0x20: jal x0, 0  # -> 0x20
        cpu2.imem.mem[9] = 32'h00000293;  // 0x24: addi x5, x0, 0
        cpu2.imem.mem[10] = 32'h00058e63;  // 0x28: beq x11, x0, 28  # -> 0x44
        cpu2.imem.mem[11] = 32'h0015f313;  // 0x2c: andi x6, x11, 1
        cpu2.imem.mem[12] = 32'h00030463;  // 0x30: beq x6, x0, 8  # -> 0x38
        cpu2.imem.mem[13] = 32'h00a282b3;  // 0x34: add x5, x5, x10
        cpu2.imem.mem[14] = 32'h00151513;  // 0x38: slli x10, x10, 1
        cpu2.imem.mem[15] = 32'h0015d593;  // 0x3c: srli x11, x11, 1
        cpu2.imem.mem[16] = 32'hfe9ff06f;  // 0x40: jal x0, -24  # -> 0x28
        cpu2.imem.mem[17] = 32'h00028513;  // 0x44: addi x10, x5, 0
        cpu2.imem.mem[18] = 32'h00008067;  // 0x48: jalr x0, 0(x1)
    end
    wire [31:0] pc3, instr3, wb3;
    wire        rw3;
    wire [4:0]  rd3;
    Rv32iCpu cpu3(
        .clk(clk), .rst(rst), .dbg_pc(pc3), .dbg_instr(instr3),
        .dbg_reg_write(rw3), .dbg_rd(rd3), .dbg_wb(wb3));
    // Program 'bubble_sort' (31 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        cpu3.imem.mem[0] = 32'h40000e13;  // 0x00: addi x28, x0, 1024
        cpu3.imem.mem[1] = 32'h00500293;  // 0x04: addi x5, x0, 5
        cpu3.imem.mem[2] = 32'h005e2023;  // 0x08: sw x5, 0(x28)
        cpu3.imem.mem[3] = 32'hffe00293;  // 0x0c: addi x5, x0, -2
        cpu3.imem.mem[4] = 32'h005e2223;  // 0x10: sw x5, 4(x28)
        cpu3.imem.mem[5] = 32'h00900293;  // 0x14: addi x5, x0, 9
        cpu3.imem.mem[6] = 32'h005e2423;  // 0x18: sw x5, 8(x28)
        cpu3.imem.mem[7] = 32'h00100293;  // 0x1c: addi x5, x0, 1
        cpu3.imem.mem[8] = 32'h005e2623;  // 0x20: sw x5, 12(x28)
        cpu3.imem.mem[9] = 32'h00700293;  // 0x24: addi x5, x0, 7
        cpu3.imem.mem[10] = 32'h005e2823;  // 0x28: sw x5, 16(x28)
        cpu3.imem.mem[11] = 32'hffd00293;  // 0x2c: addi x5, x0, -3
        cpu3.imem.mem[12] = 32'h005e2a23;  // 0x30: sw x5, 20(x28)
        cpu3.imem.mem[13] = 32'h00800293;  // 0x34: addi x5, x0, 8
        cpu3.imem.mem[14] = 32'h005e2c23;  // 0x38: sw x5, 24(x28)
        cpu3.imem.mem[15] = 32'h000e2e23;  // 0x3c: sw x0, 28(x28)
        cpu3.imem.mem[16] = 32'h00700413;  // 0x40: addi x8, x0, 7
        cpu3.imem.mem[17] = 32'h02040a63;  // 0x44: beq x8, x0, 52  # -> 0x78
        cpu3.imem.mem[18] = 32'h00000293;  // 0x48: addi x5, x0, 0
        cpu3.imem.mem[19] = 32'h000e0e93;  // 0x4c: addi x29, x28, 0
        cpu3.imem.mem[20] = 32'h000ea303;  // 0x50: lw x6, 0(x29)
        cpu3.imem.mem[21] = 32'h004ea383;  // 0x54: lw x7, 4(x29)
        cpu3.imem.mem[22] = 32'h0063d663;  // 0x58: bge x7, x6, 12  # -> 0x64
        cpu3.imem.mem[23] = 32'h007ea023;  // 0x5c: sw x7, 0(x29)
        cpu3.imem.mem[24] = 32'h006ea223;  // 0x60: sw x6, 4(x29)
        cpu3.imem.mem[25] = 32'h004e8e93;  // 0x64: addi x29, x29, 4
        cpu3.imem.mem[26] = 32'h00128293;  // 0x68: addi x5, x5, 1
        cpu3.imem.mem[27] = 32'hfe82c2e3;  // 0x6c: blt x5, x8, -28  # -> 0x50
        cpu3.imem.mem[28] = 32'hfff40413;  // 0x70: addi x8, x8, -1
        cpu3.imem.mem[29] = 32'hfd1ff06f;  // 0x74: jal x0, -48  # -> 0x44
        cpu3.imem.mem[30] = 32'h0000006f;  // 0x78: jal x0, 0  # -> 0x78
    end
    wire [31:0] pc4, instr4, wb4;
    wire        rw4;
    wire [4:0]  rd4;
    Rv32iCpu cpu4(
        .clk(clk), .rst(rst), .dbg_pc(pc4), .dbg_instr(instr4),
        .dbg_reg_write(rw4), .dbg_rd(rd4), .dbg_wb(wb4));
    // Program 'byte_ops' (97 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        cpu4.imem.mem[0] = 32'h60000413;  // 0x00: addi x8, x0, 1536
        cpu4.imem.mem[1] = 32'h80f2a2b7;  // 0x04: lui x5, 0x80f2a
        cpu4.imem.mem[2] = 32'h50128293;  // 0x08: addi x5, x5, 1281
        cpu4.imem.mem[3] = 32'h00542023;  // 0x0c: sw x5, 0(x8)
        cpu4.imem.mem[4] = 32'h00040503;  // 0x10: lb x10, 0(x8)
        cpu4.imem.mem[5] = 32'h00140583;  // 0x14: lb x11, 1(x8)
        cpu4.imem.mem[6] = 32'h00240603;  // 0x18: lb x12, 2(x8)
        cpu4.imem.mem[7] = 32'h00340683;  // 0x1c: lb x13, 3(x8)
        cpu4.imem.mem[8] = 32'h00144703;  // 0x20: lbu x14, 1(x8)
        cpu4.imem.mem[9] = 32'h00344783;  // 0x24: lbu x15, 3(x8)
        cpu4.imem.mem[10] = 32'h00041803;  // 0x28: lh x16, 0(x8)
        cpu4.imem.mem[11] = 32'h00241883;  // 0x2c: lh x17, 2(x8)
        cpu4.imem.mem[12] = 32'h00045483;  // 0x30: lhu x9, 0(x8)
        cpu4.imem.mem[13] = 32'h00245903;  // 0x34: lhu x18, 2(x8)
        cpu4.imem.mem[14] = 32'ha5a5a2b7;  // 0x38: lui x5, 0xa5a5a
        cpu4.imem.mem[15] = 32'h5a528293;  // 0x3c: addi x5, x5, 1445
        cpu4.imem.mem[16] = 32'h00542423;  // 0x40: sw x5, 8(x8)
        cpu4.imem.mem[17] = 32'h112232b7;  // 0x44: lui x5, 0x11223
        cpu4.imem.mem[18] = 32'h34428293;  // 0x48: addi x5, x5, 836
        cpu4.imem.mem[19] = 32'h00542223;  // 0x4c: sw x5, 4(x8)
        cpu4.imem.mem[20] = 32'h00442383;  // 0x50: lw x7, 4(x8)
        cpu4.imem.mem[21] = 32'h02742023;  // 0x54: sw x7, 32(x8)
        cpu4.imem.mem[22] = 32'h0ab00313;  // 0x58: addi x6, x0, 171
        cpu4.imem.mem[23] = 32'h006402a3;  // 0x5c: sb x6, 5(x8)
        cpu4.imem.mem[24] = 32'h00442383;  // 0x60: lw x7, 4(x8)
        cpu4.imem.mem[25] = 32'h02742223;  // 0x64: sw x7, 36(x8)
        cpu4.imem.mem[26] = 32'h0000c337;  // 0x68: lui x6, 0xc
        cpu4.imem.mem[27] = 32'heef30313;  // 0x6c: addi x6, x6, -273
        cpu4.imem.mem[28] = 32'h00641323;  // 0x70: sh x6, 6(x8)
        cpu4.imem.mem[29] = 32'h00442383;  // 0x74: lw x7, 4(x8)
        cpu4.imem.mem[30] = 32'h02742423;  // 0x78: sw x7, 40(x8)
        cpu4.imem.mem[31] = 32'h00001337;  // 0x7c: lui x6, 0x1
        cpu4.imem.mem[32] = 32'h23430313;  // 0x80: addi x6, x6, 564
        cpu4.imem.mem[33] = 32'h00640223;  // 0x84: sb x6, 4(x8)
        cpu4.imem.mem[34] = 32'h00442383;  // 0x88: lw x7, 4(x8)
        cpu4.imem.mem[35] = 32'h02742623;  // 0x8c: sw x7, 44(x8)
        cpu4.imem.mem[36] = 32'h00008337;  // 0x90: lui x6, 0x8
        cpu4.imem.mem[37] = 32'hfff30313;  // 0x94: addi x6, x6, -1
        cpu4.imem.mem[38] = 32'h00641223;  // 0x98: sh x6, 4(x8)
        cpu4.imem.mem[39] = 32'h00442983;  // 0x9c: lw x19, 4(x8)
        cpu4.imem.mem[40] = 32'h00441a03;  // 0xa0: lh x20, 4(x8)
        cpu4.imem.mem[41] = 32'h00641a83;  // 0xa4: lh x21, 6(x8)
        cpu4.imem.mem[42] = 32'h00740b03;  // 0xa8: lb x22, 7(x8)
        cpu4.imem.mem[43] = 32'h00042b83;  // 0xac: lw x23, 0(x8)
        cpu4.imem.mem[44] = 32'h00842c03;  // 0xb0: lw x24, 8(x8)
        cpu4.imem.mem[45] = 32'h70000f93;  // 0xb4: addi x31, x0, 1792
        cpu4.imem.mem[46] = 32'h6c6c62b7;  // 0xb8: lui x5, 0x6c6c6
        cpu4.imem.mem[47] = 32'h54828293;  // 0xbc: addi x5, x5, 1352
        cpu4.imem.mem[48] = 32'h005fa023;  // 0xc0: sw x5, 0(x31)
        cpu4.imem.mem[49] = 32'h522032b7;  // 0xc4: lui x5, 0x52203
        cpu4.imem.mem[50] = 32'hc6f28293;  // 0xc8: addi x5, x5, -913
        cpu4.imem.mem[51] = 32'h005fa223;  // 0xcc: sw x5, 4(x31)
        cpu4.imem.mem[52] = 32'h493232b7;  // 0xd0: lui x5, 0x49323
        cpu4.imem.mem[53] = 32'h35628293;  // 0xd4: addi x5, x5, 854
        cpu4.imem.mem[54] = 32'h005fa423;  // 0xd8: sw x5, 8(x31)
        cpu4.imem.mem[55] = 32'h02100293;  // 0xdc: addi x5, x0, 33
        cpu4.imem.mem[56] = 32'h005fa623;  // 0xe0: sw x5, 12(x31)
        cpu4.imem.mem[57] = 32'h00000313;  // 0xe4: addi x6, x0, 0
        cpu4.imem.mem[58] = 32'h006f83b3;  // 0xe8: add x7, x31, x6
        cpu4.imem.mem[59] = 32'h0003ce03;  // 0xec: lbu x28, 0(x7)
        cpu4.imem.mem[60] = 32'h000e0663;  // 0xf0: beq x28, x0, 12  # -> 0xfc
        cpu4.imem.mem[61] = 32'h00130313;  // 0xf4: addi x6, x6, 1
        cpu4.imem.mem[62] = 32'hff1ff06f;  // 0xf8: jal x0, -16  # -> 0xe8
        cpu4.imem.mem[63] = 32'h00000293;  // 0xfc: addi x5, x0, 0
        cpu4.imem.mem[64] = 32'h0262d663;  // 0x100: bge x5, x6, 44  # -> 0x12c
        cpu4.imem.mem[65] = 32'h005f83b3;  // 0x104: add x7, x31, x5
        cpu4.imem.mem[66] = 32'h0003ce03;  // 0x108: lbu x28, 0(x7)
        cpu4.imem.mem[67] = 32'h06100e93;  // 0x10c: addi x29, x0, 97
        cpu4.imem.mem[68] = 32'h01de4a63;  // 0x110: blt x28, x29, 20  # -> 0x124
        cpu4.imem.mem[69] = 32'h07a00e93;  // 0x114: addi x29, x0, 122
        cpu4.imem.mem[70] = 32'h01cec663;  // 0x118: blt x29, x28, 12  # -> 0x124
        cpu4.imem.mem[71] = 32'hfe0e0e13;  // 0x11c: addi x28, x28, -32
        cpu4.imem.mem[72] = 32'h01c38023;  // 0x120: sb x28, 0(x7)
        cpu4.imem.mem[73] = 32'h00128293;  // 0x124: addi x5, x5, 1
        cpu4.imem.mem[74] = 32'hfd9ff06f;  // 0x128: jal x0, -40  # -> 0x100
        cpu4.imem.mem[75] = 32'h00000293;  // 0x12c: addi x5, x0, 0
        cpu4.imem.mem[76] = 32'hfff30f13;  // 0x130: addi x30, x6, -1
        cpu4.imem.mem[77] = 32'h03e2d463;  // 0x134: bge x5, x30, 40  # -> 0x15c
        cpu4.imem.mem[78] = 32'h005f83b3;  // 0x138: add x7, x31, x5
        cpu4.imem.mem[79] = 32'h01ef8eb3;  // 0x13c: add x29, x31, x30
        cpu4.imem.mem[80] = 32'h0003ce03;  // 0x140: lbu x28, 0(x7)
        cpu4.imem.mem[81] = 32'h000ecd03;  // 0x144: lbu x26, 0(x29)
        cpu4.imem.mem[82] = 32'h01a38023;  // 0x148: sb x26, 0(x7)
        cpu4.imem.mem[83] = 32'h01ce8023;  // 0x14c: sb x28, 0(x29)
        cpu4.imem.mem[84] = 32'h00128293;  // 0x150: addi x5, x5, 1
        cpu4.imem.mem[85] = 32'hffff0f13;  // 0x154: addi x30, x30, -1
        cpu4.imem.mem[86] = 32'hfddff06f;  // 0x158: jal x0, -36  # -> 0x134
        cpu4.imem.mem[87] = 32'h00000293;  // 0x15c: addi x5, x0, 0
        cpu4.imem.mem[88] = 32'h00000d93;  // 0x160: addi x27, x0, 0
        cpu4.imem.mem[89] = 32'h0062dc63;  // 0x164: bge x5, x6, 24  # -> 0x17c
        cpu4.imem.mem[90] = 32'h005f83b3;  // 0x168: add x7, x31, x5
        cpu4.imem.mem[91] = 32'h0003ce03;  // 0x16c: lbu x28, 0(x7)
        cpu4.imem.mem[92] = 32'h01cd8db3;  // 0x170: add x27, x27, x28
        cpu4.imem.mem[93] = 32'h00128293;  // 0x174: addi x5, x5, 1
        cpu4.imem.mem[94] = 32'hfedff06f;  // 0x178: jal x0, -20  # -> 0x164
        cpu4.imem.mem[95] = 32'h000fac83;  // 0x17c: lw x25, 0(x31)
        cpu4.imem.mem[96] = 32'h0000006f;  // 0x180: jal x0, 0  # -> 0x180
    end

    reg [31:0] shadow   [0:159];   // program k, register r -> index k*32 + r
    reg [31:0] expected [0:159];
    integer i, k, cycles, errors = 0, prog_errors;
    reg [31:0] word;

    always #5 clk = ~clk;

    task check_word;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] name;
    begin
        if (got !== exp) begin
            prog_errors = prog_errors + 1;
            $display("  FAIL: %0s got=%h expected=%h", name, got, exp);
        end
    end
    endtask

    initial begin
        for (i = 0; i < 160; i = i + 1) shadow[i] = 32'h0;
        expected[0] = 32'h00000000;
        expected[1] = 32'h00000000;
        expected[2] = 32'h00000000;
        expected[3] = 32'h00000000;
        expected[4] = 32'h00000000;
        expected[5] = 32'h00000059;
        expected[6] = 32'h00000090;
        expected[7] = 32'h00000090;
        expected[8] = 32'h00000000;
        expected[9] = 32'h00000000;
        expected[10] = 32'h00000037;
        expected[11] = 32'h00000000;
        expected[12] = 32'h00000000;
        expected[13] = 32'h00000000;
        expected[14] = 32'h00000000;
        expected[15] = 32'h00000000;
        expected[16] = 32'h00000000;
        expected[17] = 32'h00000000;
        expected[18] = 32'h00000000;
        expected[19] = 32'h00000000;
        expected[20] = 32'h00000000;
        expected[21] = 32'h00000000;
        expected[22] = 32'h00000000;
        expected[23] = 32'h00000000;
        expected[24] = 32'h00000000;
        expected[25] = 32'h00000000;
        expected[26] = 32'h00000000;
        expected[27] = 32'h00000000;
        expected[28] = 32'h0000022c;
        expected[29] = 32'h0000000b;
        expected[30] = 32'h0000000b;
        expected[31] = 32'h00000000;
        expected[32] = 32'h00000000;
        expected[33] = 32'h00000000;
        expected[34] = 32'h00000000;
        expected[35] = 32'h00000000;
        expected[36] = 32'h00000000;
        expected[37] = 32'h00000008;
        expected[38] = 32'h0000031c;
        expected[39] = 32'h00000006;
        expected[40] = 32'h00000000;
        expected[41] = 32'h00000000;
        expected[42] = 32'h0000001d;
        expected[43] = 32'h00000009;
        expected[44] = 32'h00000000;
        expected[45] = 32'h00000000;
        expected[46] = 32'h00000000;
        expected[47] = 32'h00000000;
        expected[48] = 32'h00000000;
        expected[49] = 32'h00000000;
        expected[50] = 32'h00000000;
        expected[51] = 32'h00000000;
        expected[52] = 32'h00000000;
        expected[53] = 32'h00000000;
        expected[54] = 32'h00000000;
        expected[55] = 32'h00000000;
        expected[56] = 32'h00000000;
        expected[57] = 32'h00000000;
        expected[58] = 32'h00000000;
        expected[59] = 32'h00000000;
        expected[60] = 32'h00000300;
        expected[61] = 32'h00000008;
        expected[62] = 32'h00000000;
        expected[63] = 32'h00000000;
        expected[64] = 32'h00000000;
        expected[65] = 32'h0000001c;
        expected[66] = 32'h00000000;
        expected[67] = 32'h00000000;
        expected[68] = 32'h00000000;
        expected[69] = 32'h000aad1e;
        expected[70] = 32'h00000001;
        expected[71] = 32'h00000000;
        expected[72] = 32'h00000000;
        expected[73] = 32'h00000000;
        expected[74] = 32'h000aad1e;
        expected[75] = 32'h00000000;
        expected[76] = 32'h00000000;
        expected[77] = 32'h00000000;
        expected[78] = 32'h00000000;
        expected[79] = 32'h00000000;
        expected[80] = 32'h00000000;
        expected[81] = 32'h00000000;
        expected[82] = 32'h0000008f;
        expected[83] = 32'h000aad1e;
        expected[84] = 32'h00000000;
        expected[85] = 32'h00000000;
        expected[86] = 32'h00000000;
        expected[87] = 32'h00000000;
        expected[88] = 32'h00000000;
        expected[89] = 32'h00000000;
        expected[90] = 32'h00000000;
        expected[91] = 32'h00000000;
        expected[92] = 32'h00000000;
        expected[93] = 32'h00000000;
        expected[94] = 32'h00000000;
        expected[95] = 32'h00000000;
        expected[96] = 32'h00000000;
        expected[97] = 32'h00000000;
        expected[98] = 32'h00000000;
        expected[99] = 32'h00000000;
        expected[100] = 32'h00000000;
        expected[101] = 32'h00000001;
        expected[102] = 32'hfffffffd;
        expected[103] = 32'hfffffffe;
        expected[104] = 32'h00000000;
        expected[105] = 32'h00000000;
        expected[106] = 32'h00000000;
        expected[107] = 32'h00000000;
        expected[108] = 32'h00000000;
        expected[109] = 32'h00000000;
        expected[110] = 32'h00000000;
        expected[111] = 32'h00000000;
        expected[112] = 32'h00000000;
        expected[113] = 32'h00000000;
        expected[114] = 32'h00000000;
        expected[115] = 32'h00000000;
        expected[116] = 32'h00000000;
        expected[117] = 32'h00000000;
        expected[118] = 32'h00000000;
        expected[119] = 32'h00000000;
        expected[120] = 32'h00000000;
        expected[121] = 32'h00000000;
        expected[122] = 32'h00000000;
        expected[123] = 32'h00000000;
        expected[124] = 32'h00000400;
        expected[125] = 32'h00000404;
        expected[126] = 32'h00000000;
        expected[127] = 32'h00000000;
        expected[128] = 32'h00000000;
        expected[129] = 32'h00000000;
        expected[130] = 32'h00000000;
        expected[131] = 32'h00000000;
        expected[132] = 32'h00000000;
        expected[133] = 32'h0000000d;
        expected[134] = 32'h0000000d;
        expected[135] = 32'h0000070c;
        expected[136] = 32'h00000600;
        expected[137] = 32'h0000a501;
        expected[138] = 32'h00000001;
        expected[139] = 32'hffffffa5;
        expected[140] = 32'hfffffff2;
        expected[141] = 32'hffffff80;
        expected[142] = 32'h000000a5;
        expected[143] = 32'h00000080;
        expected[144] = 32'hffffa501;
        expected[145] = 32'hffff80f2;
        expected[146] = 32'h000080f2;
        expected[147] = 32'hbeef7fff;
        expected[148] = 32'h00007fff;
        expected[149] = 32'hffffbeef;
        expected[150] = 32'hffffffbe;
        expected[151] = 32'h80f2a501;
        expected[152] = 32'ha5a5a5a5;
        expected[153] = 32'h33324921;
        expected[154] = 32'h00000052;
        expected[155] = 32'h00000337;
        expected[156] = 32'h00000048;
        expected[157] = 32'h00000707;
        expected[158] = 32'h00000006;
        expected[159] = 32'h00000700;

        repeat (3) @(posedge clk);
        #1 rst = 0;

        for (cycles = 0; cycles < 400; cycles = cycles + 1) begin
            @(negedge clk);
            if (rw0 && rd0 != 5'd0) shadow[0+rd0] = wb0;
            if (rw1 && rd1 != 5'd0) shadow[32+rd1] = wb1;
            if (rw2 && rd2 != 5'd0) shadow[64+rd2] = wb2;
            if (rw3 && rd3 != 5'd0) shadow[96+rd3] = wb3;
            if (rw4 && rd4 != 5'd0) shadow[128+rd4] = wb4;
            @(posedge clk);
        end
        #1;

        // ---- fib ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[0+i], expected[0+i], "register");
        check_word({cpu0.dmem.mem[32'h203], cpu0.dmem.mem[32'h202], cpu0.dmem.mem[32'h201], cpu0.dmem.mem[32'h200]}, 32'h00000000, "mem[0x200]");
        check_word({cpu0.dmem.mem[32'h207], cpu0.dmem.mem[32'h206], cpu0.dmem.mem[32'h205], cpu0.dmem.mem[32'h204]}, 32'h00000001, "mem[0x204]");
        check_word({cpu0.dmem.mem[32'h20b], cpu0.dmem.mem[32'h20a], cpu0.dmem.mem[32'h209], cpu0.dmem.mem[32'h208]}, 32'h00000001, "mem[0x208]");
        check_word({cpu0.dmem.mem[32'h20f], cpu0.dmem.mem[32'h20e], cpu0.dmem.mem[32'h20d], cpu0.dmem.mem[32'h20c]}, 32'h00000002, "mem[0x20c]");
        check_word({cpu0.dmem.mem[32'h213], cpu0.dmem.mem[32'h212], cpu0.dmem.mem[32'h211], cpu0.dmem.mem[32'h210]}, 32'h00000003, "mem[0x210]");
        check_word({cpu0.dmem.mem[32'h217], cpu0.dmem.mem[32'h216], cpu0.dmem.mem[32'h215], cpu0.dmem.mem[32'h214]}, 32'h00000005, "mem[0x214]");
        check_word({cpu0.dmem.mem[32'h21b], cpu0.dmem.mem[32'h21a], cpu0.dmem.mem[32'h219], cpu0.dmem.mem[32'h218]}, 32'h00000008, "mem[0x218]");
        check_word({cpu0.dmem.mem[32'h21f], cpu0.dmem.mem[32'h21e], cpu0.dmem.mem[32'h21d], cpu0.dmem.mem[32'h21c]}, 32'h0000000d, "mem[0x21c]");
        check_word({cpu0.dmem.mem[32'h223], cpu0.dmem.mem[32'h222], cpu0.dmem.mem[32'h221], cpu0.dmem.mem[32'h220]}, 32'h00000015, "mem[0x220]");
        check_word({cpu0.dmem.mem[32'h227], cpu0.dmem.mem[32'h226], cpu0.dmem.mem[32'h225], cpu0.dmem.mem[32'h224]}, 32'h00000022, "mem[0x224]");
        check_word({cpu0.dmem.mem[32'h22b], cpu0.dmem.mem[32'h22a], cpu0.dmem.mem[32'h229], cpu0.dmem.mem[32'h228]}, 32'h00000037, "mem[0x228]");
        check_word(pc0, 32'h00000034, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: fib (84 instructions)");
        else $display("FAIL: fib (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- sum_array ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[32+i], expected[32+i], "register");
        check_word({cpu1.dmem.mem[32'h303], cpu1.dmem.mem[32'h302], cpu1.dmem.mem[32'h301], cpu1.dmem.mem[32'h300]}, 32'h00000003, "mem[0x300]");
        check_word({cpu1.dmem.mem[32'h307], cpu1.dmem.mem[32'h306], cpu1.dmem.mem[32'h305], cpu1.dmem.mem[32'h304]}, 32'hffffffff, "mem[0x304]");
        check_word({cpu1.dmem.mem[32'h30b], cpu1.dmem.mem[32'h30a], cpu1.dmem.mem[32'h309], cpu1.dmem.mem[32'h308]}, 32'h00000004, "mem[0x308]");
        check_word({cpu1.dmem.mem[32'h30f], cpu1.dmem.mem[32'h30e], cpu1.dmem.mem[32'h30d], cpu1.dmem.mem[32'h30c]}, 32'h00000001, "mem[0x30c]");
        check_word({cpu1.dmem.mem[32'h313], cpu1.dmem.mem[32'h312], cpu1.dmem.mem[32'h311], cpu1.dmem.mem[32'h310]}, 32'h00000005, "mem[0x310]");
        check_word({cpu1.dmem.mem[32'h317], cpu1.dmem.mem[32'h316], cpu1.dmem.mem[32'h315], cpu1.dmem.mem[32'h314]}, 32'h00000009, "mem[0x314]");
        check_word({cpu1.dmem.mem[32'h31b], cpu1.dmem.mem[32'h31a], cpu1.dmem.mem[32'h319], cpu1.dmem.mem[32'h318]}, 32'h00000002, "mem[0x318]");
        check_word({cpu1.dmem.mem[32'h31f], cpu1.dmem.mem[32'h31e], cpu1.dmem.mem[32'h31d], cpu1.dmem.mem[32'h31c]}, 32'h00000006, "mem[0x31c]");
        check_word(pc1, 32'h00000074, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: sum_array (81 instructions)");
        else $display("FAIL: sum_array (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- mul ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[64+i], expected[64+i], "register");
        check_word(pc2, 32'h00000020, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: mul (110 instructions)");
        else $display("FAIL: mul (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- bubble_sort ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[96+i], expected[96+i], "register");
        check_word({cpu3.dmem.mem[32'h403], cpu3.dmem.mem[32'h402], cpu3.dmem.mem[32'h401], cpu3.dmem.mem[32'h400]}, 32'hfffffffd, "mem[0x400]");
        check_word({cpu3.dmem.mem[32'h407], cpu3.dmem.mem[32'h406], cpu3.dmem.mem[32'h405], cpu3.dmem.mem[32'h404]}, 32'hfffffffe, "mem[0x404]");
        check_word({cpu3.dmem.mem[32'h40b], cpu3.dmem.mem[32'h40a], cpu3.dmem.mem[32'h409], cpu3.dmem.mem[32'h408]}, 32'h00000000, "mem[0x408]");
        check_word({cpu3.dmem.mem[32'h40f], cpu3.dmem.mem[32'h40e], cpu3.dmem.mem[32'h40d], cpu3.dmem.mem[32'h40c]}, 32'h00000001, "mem[0x40c]");
        check_word({cpu3.dmem.mem[32'h413], cpu3.dmem.mem[32'h412], cpu3.dmem.mem[32'h411], cpu3.dmem.mem[32'h410]}, 32'h00000005, "mem[0x410]");
        check_word({cpu3.dmem.mem[32'h417], cpu3.dmem.mem[32'h416], cpu3.dmem.mem[32'h415], cpu3.dmem.mem[32'h414]}, 32'h00000007, "mem[0x414]");
        check_word({cpu3.dmem.mem[32'h41b], cpu3.dmem.mem[32'h41a], cpu3.dmem.mem[32'h419], cpu3.dmem.mem[32'h418]}, 32'h00000008, "mem[0x418]");
        check_word({cpu3.dmem.mem[32'h41f], cpu3.dmem.mem[32'h41e], cpu3.dmem.mem[32'h41d], cpu3.dmem.mem[32'h41c]}, 32'h00000009, "mem[0x41c]");
        check_word(pc3, 32'h00000078, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: bubble_sort (252 instructions)");
        else $display("FAIL: bubble_sort (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- byte_ops ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[128+i], expected[128+i], "register");
        check_word({cpu4.dmem.mem[32'h603], cpu4.dmem.mem[32'h602], cpu4.dmem.mem[32'h601], cpu4.dmem.mem[32'h600]}, 32'h80f2a501, "mem[0x600]");
        check_word({cpu4.dmem.mem[32'h607], cpu4.dmem.mem[32'h606], cpu4.dmem.mem[32'h605], cpu4.dmem.mem[32'h604]}, 32'hbeef7fff, "mem[0x604]");
        check_word({cpu4.dmem.mem[32'h60b], cpu4.dmem.mem[32'h60a], cpu4.dmem.mem[32'h609], cpu4.dmem.mem[32'h608]}, 32'ha5a5a5a5, "mem[0x608]");
        check_word({cpu4.dmem.mem[32'h623], cpu4.dmem.mem[32'h622], cpu4.dmem.mem[32'h621], cpu4.dmem.mem[32'h620]}, 32'h11223344, "mem[0x620]");
        check_word({cpu4.dmem.mem[32'h627], cpu4.dmem.mem[32'h626], cpu4.dmem.mem[32'h625], cpu4.dmem.mem[32'h624]}, 32'h1122ab44, "mem[0x624]");
        check_word({cpu4.dmem.mem[32'h62b], cpu4.dmem.mem[32'h62a], cpu4.dmem.mem[32'h629], cpu4.dmem.mem[32'h628]}, 32'hbeefab44, "mem[0x628]");
        check_word({cpu4.dmem.mem[32'h62f], cpu4.dmem.mem[32'h62e], cpu4.dmem.mem[32'h62d], cpu4.dmem.mem[32'h62c]}, 32'hbeefab34, "mem[0x62c]");
        check_word({cpu4.dmem.mem[32'h703], cpu4.dmem.mem[32'h702], cpu4.dmem.mem[32'h701], cpu4.dmem.mem[32'h700]}, 32'h33324921, "mem[0x700]");
        check_word({cpu4.dmem.mem[32'h707], cpu4.dmem.mem[32'h706], cpu4.dmem.mem[32'h705], cpu4.dmem.mem[32'h704]}, 32'h2c205256, "mem[0x704]");
        check_word({cpu4.dmem.mem[32'h70b], cpu4.dmem.mem[32'h70a], cpu4.dmem.mem[32'h709], cpu4.dmem.mem[32'h708]}, 32'h454c4c4f, "mem[0x708]");
        check_word({cpu4.dmem.mem[32'h70f], cpu4.dmem.mem[32'h70e], cpu4.dmem.mem[32'h70d], cpu4.dmem.mem[32'h70c]}, 32'h00000048, "mem[0x70c]");
        check_word(pc4, 32'h00000180, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: byte_ops (381 instructions)");
        else $display("FAIL: byte_ops (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;

        $display("");
        $display("========================================");
        $display("Programs Test: %0d mismatch(es)", errors);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d mismatch(es)", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
