`timescale 1ns/1ps
// Part 14, Step 1: the pipeline registers.
//
// Runs the embedded pipeline_basic program (hazard-free: 3 nops between dependent
// instructions) on the single-cycle CPU and on the pipelined CPU
// at the same time, then checks
//   1. every register of the pipeline equals the single-cycle CPU's register,
//   2. every byte of the pipeline's data memory equals the single-cycle CPU's,
//   3. the registers and memory words match values produced by an external RISC-V
//      reference simulator running the same program (typed in below, not produced by the RTL).
// Registers that the program never writes (x18, x29..x31) stay X in both CPUs and are
// only compared with each other.
module PipelineBasic_tb;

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
    // Program 'pipeline_basic' (60 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        sc.imem.mem[0] = 32'h00a00093;  // 0x00: addi x1, x0, 10
        sc.imem.mem[1] = 32'h01400113;  // 0x04: addi x2, x0, 20
        sc.imem.mem[2] = 32'hff000493;  // 0x08: addi x9, x0, -16
        sc.imem.mem[3] = 32'h00000013;  // 0x0c: addi x0, x0, 0
        sc.imem.mem[4] = 32'h00000013;  // 0x10: addi x0, x0, 0
        sc.imem.mem[5] = 32'h00000013;  // 0x14: addi x0, x0, 0
        sc.imem.mem[6] = 32'h002081b3;  // 0x18: add x3, x1, x2
        sc.imem.mem[7] = 32'h40110233;  // 0x1c: sub x4, x2, x1
        sc.imem.mem[8] = 32'h0020f2b3;  // 0x20: and x5, x1, x2
        sc.imem.mem[9] = 32'h0020e333;  // 0x24: or x6, x1, x2
        sc.imem.mem[10] = 32'h0020c3b3;  // 0x28: xor x7, x1, x2
        sc.imem.mem[11] = 32'h00209413;  // 0x2c: slli x8, x1, 2
        sc.imem.mem[12] = 32'h4024d513;  // 0x30: srai x10, x9, 2
        sc.imem.mem[13] = 32'h01c4d593;  // 0x34: srli x11, x9, 28
        sc.imem.mem[14] = 32'h0014a633;  // 0x38: slt x12, x9, x1
        sc.imem.mem[15] = 32'h0014b6b3;  // 0x3c: sltu x13, x9, x1
        sc.imem.mem[16] = 32'h00500013;  // 0x40: addi x0, x0, 5
        sc.imem.mem[17] = 32'h00000013;  // 0x44: addi x0, x0, 0
        sc.imem.mem[18] = 32'h00000013;  // 0x48: addi x0, x0, 0
        sc.imem.mem[19] = 32'h00000013;  // 0x4c: addi x0, x0, 0
        sc.imem.mem[20] = 32'h00100e33;  // 0x50: add x28, x0, x1
        sc.imem.mem[21] = 32'h12345737;  // 0x54: lui x14, 0x12345
        sc.imem.mem[22] = 32'h00001797;  // 0x58: auipc x15, 0x1
        sc.imem.mem[23] = 32'hffe00993;  // 0x5c: addi x19, x0, -2
        sc.imem.mem[24] = 32'h00000013;  // 0x60: addi x0, x0, 0
        sc.imem.mem[25] = 32'h00000013;  // 0x64: addi x0, x0, 0
        sc.imem.mem[26] = 32'h00000013;  // 0x68: addi x0, x0, 0
        sc.imem.mem[27] = 32'h10302023;  // 0x6c: sw x3, 256(x0)
        sc.imem.mem[28] = 32'h10e02223;  // 0x70: sw x14, 260(x0)
        sc.imem.mem[29] = 32'h11300423;  // 0x74: sb x19, 264(x0)
        sc.imem.mem[30] = 32'h11301523;  // 0x78: sh x19, 266(x0)
        sc.imem.mem[31] = 32'h00000013;  // 0x7c: addi x0, x0, 0
        sc.imem.mem[32] = 32'h00000013;  // 0x80: addi x0, x0, 0
        sc.imem.mem[33] = 32'h00000013;  // 0x84: addi x0, x0, 0
        sc.imem.mem[34] = 32'h10002803;  // 0x88: lw x16, 256(x0)
        sc.imem.mem[35] = 32'h10402883;  // 0x8c: lw x17, 260(x0)
        sc.imem.mem[36] = 32'h10802a03;  // 0x90: lw x20, 264(x0)
        sc.imem.mem[37] = 32'h10800a83;  // 0x94: lb x21, 264(x0)
        sc.imem.mem[38] = 32'h10804b03;  // 0x98: lbu x22, 264(x0)
        sc.imem.mem[39] = 32'h10a01b83;  // 0x9c: lh x23, 266(x0)
        sc.imem.mem[40] = 32'h10a05c03;  // 0xa0: lhu x24, 266(x0)
        sc.imem.mem[41] = 32'h00000013;  // 0xa4: addi x0, x0, 0
        sc.imem.mem[42] = 32'h00000013;  // 0xa8: addi x0, x0, 0
        sc.imem.mem[43] = 32'h00000013;  // 0xac: addi x0, x0, 0
        sc.imem.mem[44] = 32'h11002623;  // 0xb0: sw x16, 268(x0)
        sc.imem.mem[45] = 32'h00000013;  // 0xb4: addi x0, x0, 0
        sc.imem.mem[46] = 32'h00000013;  // 0xb8: addi x0, x0, 0
        sc.imem.mem[47] = 32'h00000013;  // 0xbc: addi x0, x0, 0
        sc.imem.mem[48] = 32'h10c02d03;  // 0xc0: lw x26, 268(x0)
        sc.imem.mem[49] = 32'h00000013;  // 0xc4: addi x0, x0, 0
        sc.imem.mem[50] = 32'h00000013;  // 0xc8: addi x0, x0, 0
        sc.imem.mem[51] = 32'h00000013;  // 0xcc: addi x0, x0, 0
        sc.imem.mem[52] = 32'h00c00cef;  // 0xd0: jal x25, 12  # -> 0xdc
        sc.imem.mem[53] = 32'h00000013;  // 0xd4: addi x0, x0, 0
        sc.imem.mem[54] = 32'h00000013;  // 0xd8: addi x0, x0, 0
        sc.imem.mem[55] = 32'h04d00d93;  // 0xdc: addi x27, x0, 77
        sc.imem.mem[56] = 32'h00000013;  // 0xe0: addi x0, x0, 0
        sc.imem.mem[57] = 32'h00000013;  // 0xe4: addi x0, x0, 0
        sc.imem.mem[58] = 32'h00000013;  // 0xe8: addi x0, x0, 0
        sc.imem.mem[59] = 32'h0000006f;  // 0xec: jal x0, 0  # -> 0xec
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
    // Program 'pipeline_basic' (60 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        pl.imem.mem[0] = 32'h00a00093;  // 0x00: addi x1, x0, 10
        pl.imem.mem[1] = 32'h01400113;  // 0x04: addi x2, x0, 20
        pl.imem.mem[2] = 32'hff000493;  // 0x08: addi x9, x0, -16
        pl.imem.mem[3] = 32'h00000013;  // 0x0c: addi x0, x0, 0
        pl.imem.mem[4] = 32'h00000013;  // 0x10: addi x0, x0, 0
        pl.imem.mem[5] = 32'h00000013;  // 0x14: addi x0, x0, 0
        pl.imem.mem[6] = 32'h002081b3;  // 0x18: add x3, x1, x2
        pl.imem.mem[7] = 32'h40110233;  // 0x1c: sub x4, x2, x1
        pl.imem.mem[8] = 32'h0020f2b3;  // 0x20: and x5, x1, x2
        pl.imem.mem[9] = 32'h0020e333;  // 0x24: or x6, x1, x2
        pl.imem.mem[10] = 32'h0020c3b3;  // 0x28: xor x7, x1, x2
        pl.imem.mem[11] = 32'h00209413;  // 0x2c: slli x8, x1, 2
        pl.imem.mem[12] = 32'h4024d513;  // 0x30: srai x10, x9, 2
        pl.imem.mem[13] = 32'h01c4d593;  // 0x34: srli x11, x9, 28
        pl.imem.mem[14] = 32'h0014a633;  // 0x38: slt x12, x9, x1
        pl.imem.mem[15] = 32'h0014b6b3;  // 0x3c: sltu x13, x9, x1
        pl.imem.mem[16] = 32'h00500013;  // 0x40: addi x0, x0, 5
        pl.imem.mem[17] = 32'h00000013;  // 0x44: addi x0, x0, 0
        pl.imem.mem[18] = 32'h00000013;  // 0x48: addi x0, x0, 0
        pl.imem.mem[19] = 32'h00000013;  // 0x4c: addi x0, x0, 0
        pl.imem.mem[20] = 32'h00100e33;  // 0x50: add x28, x0, x1
        pl.imem.mem[21] = 32'h12345737;  // 0x54: lui x14, 0x12345
        pl.imem.mem[22] = 32'h00001797;  // 0x58: auipc x15, 0x1
        pl.imem.mem[23] = 32'hffe00993;  // 0x5c: addi x19, x0, -2
        pl.imem.mem[24] = 32'h00000013;  // 0x60: addi x0, x0, 0
        pl.imem.mem[25] = 32'h00000013;  // 0x64: addi x0, x0, 0
        pl.imem.mem[26] = 32'h00000013;  // 0x68: addi x0, x0, 0
        pl.imem.mem[27] = 32'h10302023;  // 0x6c: sw x3, 256(x0)
        pl.imem.mem[28] = 32'h10e02223;  // 0x70: sw x14, 260(x0)
        pl.imem.mem[29] = 32'h11300423;  // 0x74: sb x19, 264(x0)
        pl.imem.mem[30] = 32'h11301523;  // 0x78: sh x19, 266(x0)
        pl.imem.mem[31] = 32'h00000013;  // 0x7c: addi x0, x0, 0
        pl.imem.mem[32] = 32'h00000013;  // 0x80: addi x0, x0, 0
        pl.imem.mem[33] = 32'h00000013;  // 0x84: addi x0, x0, 0
        pl.imem.mem[34] = 32'h10002803;  // 0x88: lw x16, 256(x0)
        pl.imem.mem[35] = 32'h10402883;  // 0x8c: lw x17, 260(x0)
        pl.imem.mem[36] = 32'h10802a03;  // 0x90: lw x20, 264(x0)
        pl.imem.mem[37] = 32'h10800a83;  // 0x94: lb x21, 264(x0)
        pl.imem.mem[38] = 32'h10804b03;  // 0x98: lbu x22, 264(x0)
        pl.imem.mem[39] = 32'h10a01b83;  // 0x9c: lh x23, 266(x0)
        pl.imem.mem[40] = 32'h10a05c03;  // 0xa0: lhu x24, 266(x0)
        pl.imem.mem[41] = 32'h00000013;  // 0xa4: addi x0, x0, 0
        pl.imem.mem[42] = 32'h00000013;  // 0xa8: addi x0, x0, 0
        pl.imem.mem[43] = 32'h00000013;  // 0xac: addi x0, x0, 0
        pl.imem.mem[44] = 32'h11002623;  // 0xb0: sw x16, 268(x0)
        pl.imem.mem[45] = 32'h00000013;  // 0xb4: addi x0, x0, 0
        pl.imem.mem[46] = 32'h00000013;  // 0xb8: addi x0, x0, 0
        pl.imem.mem[47] = 32'h00000013;  // 0xbc: addi x0, x0, 0
        pl.imem.mem[48] = 32'h10c02d03;  // 0xc0: lw x26, 268(x0)
        pl.imem.mem[49] = 32'h00000013;  // 0xc4: addi x0, x0, 0
        pl.imem.mem[50] = 32'h00000013;  // 0xc8: addi x0, x0, 0
        pl.imem.mem[51] = 32'h00000013;  // 0xcc: addi x0, x0, 0
        pl.imem.mem[52] = 32'h00c00cef;  // 0xd0: jal x25, 12  # -> 0xdc
        pl.imem.mem[53] = 32'h00000013;  // 0xd4: addi x0, x0, 0
        pl.imem.mem[54] = 32'h00000013;  // 0xd8: addi x0, x0, 0
        pl.imem.mem[55] = 32'h04d00d93;  // 0xdc: addi x27, x0, 77
        pl.imem.mem[56] = 32'h00000013;  // 0xe0: addi x0, x0, 0
        pl.imem.mem[57] = 32'h00000013;  // 0xe4: addi x0, x0, 0
        pl.imem.mem[58] = 32'h00000013;  // 0xe8: addi x0, x0, 0
        pl.imem.mem[59] = 32'h0000006f;  // 0xec: jal x0, 0  # -> 0xec
    end

    // expected register values from the external reference (x = never written, not checked)
    reg [31:0] exp_reg   [0:31];
    reg        exp_valid [0:31];

    task set_exp(input integer r, input [31:0] v);
        begin exp_reg[r] = v; exp_valid[r] = 1'b1; end
    endtask

    task check(input [511:0] name, input [31:0] got, input [31:0] exp);
        begin
            total = total + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s: got %h expected %h", name, got, exp);
            end
        end
    endtask

    function [31:0] pl_word(input integer a);
        pl_word = {pl.dmem.mem[a+3], pl.dmem.mem[a+2], pl.dmem.mem[a+1], pl.dmem.mem[a]};
    endfunction

    reg [31:0] sreg, preg;

    initial begin
        for (i = 0; i < 32; i = i + 1) exp_valid[i] = 1'b0;
        set_exp(0,  32'h00000000);  set_exp(1,  32'h0000000a);
        set_exp(2,  32'h00000014);  set_exp(3,  32'h0000001e);
        set_exp(4,  32'h0000000a);  set_exp(5,  32'h00000000);
        set_exp(6,  32'h0000001e);  set_exp(7,  32'h0000001e);
        set_exp(8,  32'h00000028);  set_exp(9,  32'hfffffff0);
        set_exp(10, 32'hfffffffc);  set_exp(11, 32'h0000000f);
        set_exp(12, 32'h00000001);  set_exp(13, 32'h00000000);
        set_exp(14, 32'h12345000);  set_exp(15, 32'h00001058);
        set_exp(16, 32'h0000001e);  set_exp(17, 32'h12345000);
        set_exp(19, 32'hfffffffe);  set_exp(20, 32'hfffe00fe);
        set_exp(21, 32'hfffffffe);  set_exp(22, 32'h000000fe);
        set_exp(23, 32'hfffffffe);  set_exp(24, 32'h0000fffe);
        set_exp(25, 32'h000000d4);  set_exp(26, 32'h0000001e);
        set_exp(27, 32'h0000004d);  set_exp(28, 32'h0000000a);

        // reset, release, run: the program is 58 instructions + halt loop
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (150) @(posedge clk);
        #1;

        // 1 + 3: registers
        for (i = 0; i < 32; i = i + 1) begin
            sreg = sc.rf.reg_out[i];
            preg = pl.rf.reg_out[i];
            check("pipeline x == single-cycle x", preg, sreg);
            if (exp_valid[i]) begin
                check("pipeline x == reference", preg, exp_reg[i]);
                if (preg !== exp_reg[i]) $display("     (register x%0d)", i);
            end
            if (preg !== sreg) $display("     (register x%0d)", i);
        end

        // 2: every data-memory byte, single-cycle vs pipeline
        for (i = 0; i < 4096; i = i + 1)
            check("data memory byte", pl.dmem.mem[i], sc.dmem.mem[i]);

        // 3: memory words from the reference simulator
        check("mem[0x100]", pl_word(32'h100), 32'h0000001e);
        check("mem[0x104]", pl_word(32'h104), 32'h12345000);
        check("mem[0x108]", pl_word(32'h108), 32'hfffe00fe);
        check("mem[0x10c]", pl_word(32'h10c), 32'h0000001e);

        // both CPUs should be sitting in the halt loop (jal x0, halt at 0xec)
        check("single-cycle PC in halt loop", s_pc, 32'h000000ec);

        $display("");
        if (errors != 0) $fatal(1, "%0d of %0d checks failed", errors, total);
        $display("PASS: %0d checks, pipeline matches single-cycle CPU and reference", total);
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end

endmodule
