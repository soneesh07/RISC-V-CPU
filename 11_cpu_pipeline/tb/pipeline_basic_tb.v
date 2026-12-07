`timescale 1ns/1ps
// Part 14, Step 1: the pipeline registers.
//
// Runs 11_cpu_pipeline/tb/pipeline_basic.hex (hazard-free: 3 nops between dependent
// instructions, see pipeline_basic.s) on the single-cycle CPU and on the pipelined CPU
// at the same time, then checks
//   1. every register of the pipeline equals the single-cycle CPU's register,
//   2. every byte of the pipeline's data memory equals the single-cycle CPU's,
//   3. the registers and memory words match values produced by the Python reference
//      simulator (09_assembler_programs/tools/rvsim.py) on the same hex file.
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
    Rv32iCpu #(.PROGRAM("11_cpu_pipeline/tb/pipeline_basic.hex")) sc(
        .clk(clk), .rst(rst),
        .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb)
    );

    // pipelined CPU
    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu #(.PROGRAM("11_cpu_pipeline/tb/pipeline_basic.hex")) pl(
        .clk(clk), .rst(rst),
        .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb)
    );

    // expected register values from rvsim.py (x = never written, not checked)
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
