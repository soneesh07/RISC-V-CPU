`timescale 1ns/1ps
// Part 14, Step 4: branches, jumps and flushing, compared with the single-cycle CPU.
// x31 and mem[256..259] are written only by wrong-path instructions.
module Branch_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    localparam [31:0] HALT = 32'h000000c8;
    integer i, errors = 0, total = 0, stalls = 0, flushes = 0;

    wire [31:0] s_pc, s_instr, s_wb;
    wire        s_rw;
    wire [4:0]  s_rd;
    Rv32iCpu #(.PROGRAM("11_cpu_pipeline/tb/branch.hex")) sc(
        .clk(clk), .rst(rst),
        .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb)
    );

    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu #(.PROGRAM("11_cpu_pipeline/tb/branch.hex")) pl(
        .clk(clk), .rst(rst),
        .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb)
    );

    // count stalls and flushes until the halt loop first reaches EX
    reg done = 0;
    always @(negedge clk) if (!rst && !done) begin
        if (pl.id_ex_jump && pl.id_ex_pc == HALT) done = 1;
        else begin
            if (pl.stall) stalls = stalls + 1;
            if (pl.flush) flushes = flushes + 1;
        end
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
        repeat (200) @(posedge clk);
        #1;
        for (i = 0; i < 32; i = i + 1)
            check("reg vs single-cycle", i, pl.rf.reg_out[i], sc.rf.reg_out[i]);
        for (i = 0; i < 4096; i = i + 1)
            check("mem vs single-cycle", i, pl.dmem.mem[i], sc.dmem.mem[i]);
        check("wrong-path x", 31, pl.rf.reg_out[31], 0);
        check("wrong-path link x", 15, pl.rf.reg_out[15], 0);
        for (i = 256; i < 260; i = i + 1)
            check("wrong-path store", i, pl.dmem.mem[i], 0);
        check("x", 3,  pl.rf.reg_out[3],  3);
        check("x", 5,  pl.rf.reg_out[5],  4);
        check("link x7", 7, pl.rf.reg_out[7], pl.rf.reg_out[6]);
        check("x", 11, pl.rf.reg_out[11], 5);
        check("x", 16, pl.rf.reg_out[16], 16);
        check("halted", 0, {31'd0, done}, 1);
        check("stall cycles", 0, stalls, 2);
        check("flushes", 0, flushes, 12);
        if (errors != 0) $fatal(1, "%0d of %0d checks failed", errors, total);
        $display("PASS: %0d checks, %0d flushes, %0d stalls, no wrong-path commit, matches single-cycle CPU", total, flushes, stalls);
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end

endmodule
