`timescale 1ns/1ps
// Part 14, Step 3: load-use stalling, compared with the single-cycle CPU.
// Also counts stall cycles: the program has exactly 6 load-use stalls.
module Hazard_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    integer i, errors = 0, total = 0, stalls = 0;

    wire [31:0] s_pc, s_instr, s_wb;
    wire        s_rw;
    wire [4:0]  s_rd;
    Rv32iCpu sc(
        .clk(clk), .rst(rst),
        .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb)
    );
    // Program 'hazard' (27 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        sc.imem.mem[0] = 32'h10000493;  // 0x00: addi x9, x0, 256
        sc.imem.mem[1] = 32'h00700093;  // 0x04: addi x1, x0, 7
        sc.imem.mem[2] = 32'h0014a023;  // 0x08: sw x1, 0(x9)
        sc.imem.mem[3] = 32'h00900113;  // 0x0c: addi x2, x0, 9
        sc.imem.mem[4] = 32'h0024a223;  // 0x10: sw x2, 4(x9)
        sc.imem.mem[5] = 32'h0094a623;  // 0x14: sw x9, 12(x9)
        sc.imem.mem[6] = 32'h0004a183;  // 0x18: lw x3, 0(x9)
        sc.imem.mem[7] = 32'h00318233;  // 0x1c: add x4, x3, x3
        sc.imem.mem[8] = 32'h0044a283;  // 0x20: lw x5, 4(x9)
        sc.imem.mem[9] = 32'h00000013;  // 0x24: addi x0, x0, 0
        sc.imem.mem[10] = 32'h00528333;  // 0x28: add x6, x5, x5
        sc.imem.mem[11] = 32'h0004a383;  // 0x2c: lw x7, 0(x9)
        sc.imem.mem[12] = 32'h0074a423;  // 0x30: sw x7, 8(x9)
        sc.imem.mem[13] = 32'h00c4a603;  // 0x34: lw x12, 12(x9)
        sc.imem.mem[14] = 32'h00062683;  // 0x38: lw x13, 0(x12)
        sc.imem.mem[15] = 32'h0004a003;  // 0x3c: lw x0, 0(x9)
        sc.imem.mem[16] = 32'h00000833;  // 0x40: add x16, x0, x0
        sc.imem.mem[17] = 32'h0004a883;  // 0x44: lw x17, 0(x9)
        sc.imem.mem[18] = 32'h00088937;  // 0x48: lui x18, 0x88
        sc.imem.mem[19] = 32'h00c4a983;  // 0x4c: lw x19, 12(x9)
        sc.imem.mem[20] = 32'h0009aa03;  // 0x50: lw x20, 0(x19)
        sc.imem.mem[21] = 32'h014a0ab3;  // 0x54: add x21, x20, x20
        sc.imem.mem[22] = 32'h0044ab03;  // 0x58: lw x22, 4(x9)
        sc.imem.mem[23] = 32'h41608bb3;  // 0x5c: sub x23, x1, x22
        sc.imem.mem[24] = 32'h0000006f;  // 0x60: jal x0, 0  # -> 0x60
        sc.imem.mem[25] = 32'h00000013;  // 0x64: addi x0, x0, 0
        sc.imem.mem[26] = 32'h00000013;  // 0x68: addi x0, x0, 0
    end

    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu pl(
        .clk(clk), .rst(rst),
        .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb)
    );
    // Program 'hazard' (27 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        pl.imem.mem[0] = 32'h10000493;  // 0x00: addi x9, x0, 256
        pl.imem.mem[1] = 32'h00700093;  // 0x04: addi x1, x0, 7
        pl.imem.mem[2] = 32'h0014a023;  // 0x08: sw x1, 0(x9)
        pl.imem.mem[3] = 32'h00900113;  // 0x0c: addi x2, x0, 9
        pl.imem.mem[4] = 32'h0024a223;  // 0x10: sw x2, 4(x9)
        pl.imem.mem[5] = 32'h0094a623;  // 0x14: sw x9, 12(x9)
        pl.imem.mem[6] = 32'h0004a183;  // 0x18: lw x3, 0(x9)
        pl.imem.mem[7] = 32'h00318233;  // 0x1c: add x4, x3, x3
        pl.imem.mem[8] = 32'h0044a283;  // 0x20: lw x5, 4(x9)
        pl.imem.mem[9] = 32'h00000013;  // 0x24: addi x0, x0, 0
        pl.imem.mem[10] = 32'h00528333;  // 0x28: add x6, x5, x5
        pl.imem.mem[11] = 32'h0004a383;  // 0x2c: lw x7, 0(x9)
        pl.imem.mem[12] = 32'h0074a423;  // 0x30: sw x7, 8(x9)
        pl.imem.mem[13] = 32'h00c4a603;  // 0x34: lw x12, 12(x9)
        pl.imem.mem[14] = 32'h00062683;  // 0x38: lw x13, 0(x12)
        pl.imem.mem[15] = 32'h0004a003;  // 0x3c: lw x0, 0(x9)
        pl.imem.mem[16] = 32'h00000833;  // 0x40: add x16, x0, x0
        pl.imem.mem[17] = 32'h0004a883;  // 0x44: lw x17, 0(x9)
        pl.imem.mem[18] = 32'h00088937;  // 0x48: lui x18, 0x88
        pl.imem.mem[19] = 32'h00c4a983;  // 0x4c: lw x19, 12(x9)
        pl.imem.mem[20] = 32'h0009aa03;  // 0x50: lw x20, 0(x19)
        pl.imem.mem[21] = 32'h014a0ab3;  // 0x54: add x21, x20, x20
        pl.imem.mem[22] = 32'h0044ab03;  // 0x58: lw x22, 4(x9)
        pl.imem.mem[23] = 32'h41608bb3;  // 0x5c: sub x23, x1, x22
        pl.imem.mem[24] = 32'h0000006f;  // 0x60: jal x0, 0  # -> 0x60
        pl.imem.mem[25] = 32'h00000013;  // 0x64: addi x0, x0, 0
        pl.imem.mem[26] = 32'h00000013;  // 0x68: addi x0, x0, 0
    end

    // count stall cycles (sampled just before each rising edge)
    always @(negedge clk) if (!rst && pl.stall) stalls = stalls + 1;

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
        // hand-computed values (also checked with the external reference)
        check("x", 4,  pl.rf.reg_out[4],  14);
        check("x", 6,  pl.rf.reg_out[6],  18);
        check("x", 13, pl.rf.reg_out[13], 7);
        check("x", 16, pl.rf.reg_out[16], 0);
        check("x", 18, pl.rf.reg_out[18], 32'h00088000);
        check("x", 21, pl.rf.reg_out[21], 14);
        check("x", 23, pl.rf.reg_out[23], 32'hfffffffe);
        check("byte", 264, pl.dmem.mem[264], 7);
        check("stall cycles", 0, stalls, 6);
        if (errors != 0) $fatal(1, "%0d of %0d checks failed", errors, total);
        $display("PASS: %0d checks, load-use stalls correct (%0d stall cycles), matches single-cycle CPU", total, stalls);
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end

endmodule
