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
    Rv32iCpu #(.PROGRAM("11_cpu_pipeline/tb/forwarding.hex")) sc(
        .clk(clk), .rst(rst),
        .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb)
    );

    // pipelined CPU
    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu #(.PROGRAM("11_cpu_pipeline/tb/forwarding.hex")) pl(
        .clk(clk), .rst(rst),
        .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb)
    );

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
