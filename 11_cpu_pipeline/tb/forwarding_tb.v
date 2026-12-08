`timescale 1ns/1ps
// Part 14, Step 2: forwarding, compared with the single-cycle CPU.
module Forwarding_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    integer i, errors = 0, total = 0;

    // reference CPU (single cycle)
    wire [31:0] s_pc, s_instr, s_wb;
    wire        s_rw;
    wire [4:0]  s_rd;
    Rv32iCpu sc(
        .clk(clk), .rst(rst),
        .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb)
    );
    // Program 'forwarding' (50 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        sc.imem.mem[0] = 32'h00500093;  // 0x00: addi x1, x0, 5
        sc.imem.mem[1] = 32'h00108133;  // 0x04: add x2, x1, x1
        sc.imem.mem[2] = 32'h001101b3;  // 0x08: add x3, x2, x1
        sc.imem.mem[3] = 32'h00000013;  // 0x0c: addi x0, x0, 0
        sc.imem.mem[4] = 32'h00218233;  // 0x10: add x4, x3, x2
        sc.imem.mem[5] = 32'h00100293;  // 0x14: addi x5, x0, 1
        sc.imem.mem[6] = 32'h00128293;  // 0x18: addi x5, x5, 1
        sc.imem.mem[7] = 32'h00128293;  // 0x1c: addi x5, x5, 1
        sc.imem.mem[8] = 32'h00028333;  // 0x20: add x6, x5, x0
        sc.imem.mem[9] = 32'h06300013;  // 0x24: addi x0, x0, 99
        sc.imem.mem[10] = 32'h000003b3;  // 0x28: add x7, x0, x0
        sc.imem.mem[11] = 32'h00600433;  // 0x2c: add x8, x0, x6
        sc.imem.mem[12] = 32'h10000493;  // 0x30: addi x9, x0, 256
        sc.imem.mem[13] = 32'h04d00513;  // 0x34: addi x10, x0, 77
        sc.imem.mem[14] = 32'h00a4a023;  // 0x38: sw x10, 0(x9)
        sc.imem.mem[15] = 32'h02100593;  // 0x3c: addi x11, x0, 33
        sc.imem.mem[16] = 32'h00000013;  // 0x40: addi x0, x0, 0
        sc.imem.mem[17] = 32'h00b49223;  // 0x44: sh x11, 4(x9)
        sc.imem.mem[18] = 32'hfff00613;  // 0x48: addi x12, x0, -1
        sc.imem.mem[19] = 32'h00000013;  // 0x4c: addi x0, x0, 0
        sc.imem.mem[20] = 32'h00000013;  // 0x50: addi x0, x0, 0
        sc.imem.mem[21] = 32'h00c48423;  // 0x54: sb x12, 8(x9)
        sc.imem.mem[22] = 32'h0004a683;  // 0x58: lw x13, 0(x9)
        sc.imem.mem[23] = 32'h00000013;  // 0x5c: addi x0, x0, 0
        sc.imem.mem[24] = 32'h00168733;  // 0x60: add x14, x13, x1
        sc.imem.mem[25] = 32'h123457b7;  // 0x64: lui x15, 0x12345
        sc.imem.mem[26] = 32'h06778793;  // 0x68: addi x15, x15, 103
        sc.imem.mem[27] = 32'h00000817;  // 0x6c: auipc x16, 0x0
        sc.imem.mem[28] = 32'h00480813;  // 0x70: addi x16, x16, 4
        sc.imem.mem[29] = 32'h00300893;  // 0x74: addi x17, x0, 3
        sc.imem.mem[30] = 32'h01188863;  // 0x78: beq x17, x17, 16  # -> 0x88
        sc.imem.mem[31] = 32'h00000013;  // 0x7c: addi x0, x0, 0
        sc.imem.mem[32] = 32'h00000013;  // 0x80: addi x0, x0, 0
        sc.imem.mem[33] = 32'h06f00913;  // 0x84: addi x18, x0, 111
        sc.imem.mem[34] = 32'h01600913;  // 0x88: addi x18, x0, 22
        sc.imem.mem[35] = 32'h010009ef;  // 0x8c: jal x19, 16  # -> 0x9c
        sc.imem.mem[36] = 32'h00000013;  // 0x90: addi x0, x0, 0
        sc.imem.mem[37] = 32'h00000013;  // 0x94: addi x0, x0, 0
        sc.imem.mem[38] = 32'h06f00a13;  // 0x98: addi x20, x0, 111
        sc.imem.mem[39] = 32'h00098a33;  // 0x9c: add x20, x19, x0
        sc.imem.mem[40] = 32'h00000a97;  // 0xa0: auipc x21, 0x0
        sc.imem.mem[41] = 32'h018a8a93;  // 0xa4: addi x21, x21, 24
        sc.imem.mem[42] = 32'h000a8b67;  // 0xa8: jalr x22, 0(x21)
        sc.imem.mem[43] = 32'h00000013;  // 0xac: addi x0, x0, 0
        sc.imem.mem[44] = 32'h00000013;  // 0xb0: addi x0, x0, 0
        sc.imem.mem[45] = 32'h06f00b93;  // 0xb4: addi x23, x0, 111
        sc.imem.mem[46] = 32'h02c00b93;  // 0xb8: addi x23, x0, 44
        sc.imem.mem[47] = 32'h0000006f;  // 0xbc: jal x0, 0  # -> 0xbc
        sc.imem.mem[48] = 32'h00000013;  // 0xc0: addi x0, x0, 0
        sc.imem.mem[49] = 32'h00000013;  // 0xc4: addi x0, x0, 0
    end

    // pipelined CPU
    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu pl(
        .clk(clk), .rst(rst),
        .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb)
    );
    // Program 'forwarding' (50 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        pl.imem.mem[0] = 32'h00500093;  // 0x00: addi x1, x0, 5
        pl.imem.mem[1] = 32'h00108133;  // 0x04: add x2, x1, x1
        pl.imem.mem[2] = 32'h001101b3;  // 0x08: add x3, x2, x1
        pl.imem.mem[3] = 32'h00000013;  // 0x0c: addi x0, x0, 0
        pl.imem.mem[4] = 32'h00218233;  // 0x10: add x4, x3, x2
        pl.imem.mem[5] = 32'h00100293;  // 0x14: addi x5, x0, 1
        pl.imem.mem[6] = 32'h00128293;  // 0x18: addi x5, x5, 1
        pl.imem.mem[7] = 32'h00128293;  // 0x1c: addi x5, x5, 1
        pl.imem.mem[8] = 32'h00028333;  // 0x20: add x6, x5, x0
        pl.imem.mem[9] = 32'h06300013;  // 0x24: addi x0, x0, 99
        pl.imem.mem[10] = 32'h000003b3;  // 0x28: add x7, x0, x0
        pl.imem.mem[11] = 32'h00600433;  // 0x2c: add x8, x0, x6
        pl.imem.mem[12] = 32'h10000493;  // 0x30: addi x9, x0, 256
        pl.imem.mem[13] = 32'h04d00513;  // 0x34: addi x10, x0, 77
        pl.imem.mem[14] = 32'h00a4a023;  // 0x38: sw x10, 0(x9)
        pl.imem.mem[15] = 32'h02100593;  // 0x3c: addi x11, x0, 33
        pl.imem.mem[16] = 32'h00000013;  // 0x40: addi x0, x0, 0
        pl.imem.mem[17] = 32'h00b49223;  // 0x44: sh x11, 4(x9)
        pl.imem.mem[18] = 32'hfff00613;  // 0x48: addi x12, x0, -1
        pl.imem.mem[19] = 32'h00000013;  // 0x4c: addi x0, x0, 0
        pl.imem.mem[20] = 32'h00000013;  // 0x50: addi x0, x0, 0
        pl.imem.mem[21] = 32'h00c48423;  // 0x54: sb x12, 8(x9)
        pl.imem.mem[22] = 32'h0004a683;  // 0x58: lw x13, 0(x9)
        pl.imem.mem[23] = 32'h00000013;  // 0x5c: addi x0, x0, 0
        pl.imem.mem[24] = 32'h00168733;  // 0x60: add x14, x13, x1
        pl.imem.mem[25] = 32'h123457b7;  // 0x64: lui x15, 0x12345
        pl.imem.mem[26] = 32'h06778793;  // 0x68: addi x15, x15, 103
        pl.imem.mem[27] = 32'h00000817;  // 0x6c: auipc x16, 0x0
        pl.imem.mem[28] = 32'h00480813;  // 0x70: addi x16, x16, 4
        pl.imem.mem[29] = 32'h00300893;  // 0x74: addi x17, x0, 3
        pl.imem.mem[30] = 32'h01188863;  // 0x78: beq x17, x17, 16  # -> 0x88
        pl.imem.mem[31] = 32'h00000013;  // 0x7c: addi x0, x0, 0
        pl.imem.mem[32] = 32'h00000013;  // 0x80: addi x0, x0, 0
        pl.imem.mem[33] = 32'h06f00913;  // 0x84: addi x18, x0, 111
        pl.imem.mem[34] = 32'h01600913;  // 0x88: addi x18, x0, 22
        pl.imem.mem[35] = 32'h010009ef;  // 0x8c: jal x19, 16  # -> 0x9c
        pl.imem.mem[36] = 32'h00000013;  // 0x90: addi x0, x0, 0
        pl.imem.mem[37] = 32'h00000013;  // 0x94: addi x0, x0, 0
        pl.imem.mem[38] = 32'h06f00a13;  // 0x98: addi x20, x0, 111
        pl.imem.mem[39] = 32'h00098a33;  // 0x9c: add x20, x19, x0
        pl.imem.mem[40] = 32'h00000a97;  // 0xa0: auipc x21, 0x0
        pl.imem.mem[41] = 32'h018a8a93;  // 0xa4: addi x21, x21, 24
        pl.imem.mem[42] = 32'h000a8b67;  // 0xa8: jalr x22, 0(x21)
        pl.imem.mem[43] = 32'h00000013;  // 0xac: addi x0, x0, 0
        pl.imem.mem[44] = 32'h00000013;  // 0xb0: addi x0, x0, 0
        pl.imem.mem[45] = 32'h06f00b93;  // 0xb4: addi x23, x0, 111
        pl.imem.mem[46] = 32'h02c00b93;  // 0xb8: addi x23, x0, 44
        pl.imem.mem[47] = 32'h0000006f;  // 0xbc: jal x0, 0  # -> 0xbc
        pl.imem.mem[48] = 32'h00000013;  // 0xc0: addi x0, x0, 0
        pl.imem.mem[49] = 32'h00000013;  // 0xc4: addi x0, x0, 0
    end

    task check(input [255:0] name, input integer idx, input [31:0] got, input [31:0] exp);
        begin
            total = total + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s %0d: got %h expected %h", name, idx, got, exp);
            end
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (100) @(posedge clk);
        #1;
        for (i = 0; i < 32; i = i + 1)
            check("reg vs single-cycle", i, pl.rf.reg_out[i], sc.rf.reg_out[i]);
        for (i = 0; i < 4096; i = i + 1)
            check("mem vs single-cycle", i, pl.dmem.mem[i], sc.dmem.mem[i]);
        // hand-computed values
        check("x", 2, pl.rf.reg_out[2], 10);
        check("x", 3, pl.rf.reg_out[3], 15);
        check("x", 4, pl.rf.reg_out[4], 25);
        check("x", 6, pl.rf.reg_out[6], 3);
        check("x", 7, pl.rf.reg_out[7], 0);
        check("x", 8, pl.rf.reg_out[8], 3);
        check("x", 14, pl.rf.reg_out[14], 82);
        check("x", 15, pl.rf.reg_out[15], 32'h12345067);
        check("x", 18, pl.rf.reg_out[18], 22);
        check("x", 23, pl.rf.reg_out[23], 44);
        check("byte", 256, pl.dmem.mem[256], 77);
        check("byte", 260, pl.dmem.mem[260], 33);
        check("byte", 264, pl.dmem.mem[264], 8'hff);
        if (errors != 0) $fatal(1, "%0d of %0d checks failed", errors, total);
        $display("PASS: %0d checks, forwarding matches single-cycle CPU", total);
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end

endmodule
