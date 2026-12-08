`timescale 1ns/1ps
// Mid-run reset test for Rv32iCpu: while rst is high, nothing may be committed.
//
// rst forces the PC to 0, so the instruction at address 0 is fetched during reset.
// Without write gating it would write a register / memory on every reset cycle.
// Registers start as X, so this has to be tested in the middle of a run, when
// they hold defined values.
//
//   program A (dutA)     0: addi x1,x0,1   4: addi x1,x0,2   8: jal x0,-8
//                        reset while x1 == 2; a leaked write at address 0 makes x1 == 1.
//   program B (dutB)     0: sw x1,0(x0)    4: addi x1,x0,0x55 8: jal x0,-8
//                        mem[0] is cleared at reset; a leaked write puts 0x55 back.
module Rv32iCpuReset_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    integer errors = 0, total = 0, guard;

    wire [31:0] pcA, instrA, wbA, pcB, instrB, wbB;
    wire        rwA, rwB;
    wire [4:0]  rdA, rdB;

    Rv32iCpu dutA(
        .clk(clk), .rst(rst), .dbg_pc(pcA), .dbg_instr(instrA),
        .dbg_reg_write(rwA), .dbg_rd(rdA), .dbg_wb(wbA));
    // Program 'reset_reg_prog' (3 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        dutA.imem.mem[0] = 32'h00100093;  // 0x00: addi x1, x0, 1
        dutA.imem.mem[1] = 32'h00200093;  // 0x04: addi x1, x0, 2
        dutA.imem.mem[2] = 32'hff9ff06f;  // 0x08: jal x0, -8  # -> 0x0
    end

    Rv32iCpu dutB(
        .clk(clk), .rst(rst), .dbg_pc(pcB), .dbg_instr(instrB),
        .dbg_reg_write(rwB), .dbg_rd(rdB), .dbg_wb(wbB));
    // Program 'reset_mem_prog' (3 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        dutB.imem.mem[0] = 32'h00102023;  // 0x00: sw x1, 0(x0)
        dutB.imem.mem[1] = 32'h05500093;  // 0x04: addi x1, x0, 85
        dutB.imem.mem[2] = 32'hff9ff06f;  // 0x08: jal x0, -8  # -> 0x0
    end

    wire [31:0] x1A = dutA.rf.reg_out[1];
    wire [31:0] memB0 = {dutB.dmem.mem[3], dutB.dmem.mem[2], dutB.dmem.mem[1], dutB.dmem.mem[0]};

    task check(input [511:0] name, input [31:0] got, input [31:0] exp);
        begin
            total = total + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s: got %h expected %h", name, got, exp);
            end else
                $display("ok   %0s = %h", name, got);
        end
    endtask

    initial begin
        // initial reset, then run until both programs are in their loop
        repeat (3) @(posedge clk);
        #1 rst = 0;

        guard = 0;
        while ((x1A !== 32'd2 || memB0 !== 32'h55) && guard < 50) begin
            @(posedge clk); #1; guard = guard + 1;
        end
        check("reached mid-run state (x1)",     x1A,   32'd2);
        check("reached mid-run state (mem[0])", memB0, 32'h55);

        // ---- mid-run reset, 4 cycles ----
        // (this is off-edge, so the hierarchical clear cannot race the DUT)
        rst = 1;
        dutB.dmem.mem[0] = 8'h00; dutB.dmem.mem[1] = 8'h00;
        dutB.dmem.mem[2] = 8'h00; dutB.dmem.mem[3] = 8'h00;
        repeat (4) begin
            @(posedge clk); #1;
            check("reset: PC A",             pcA,   32'd0);
            check("reset: dbg_reg_write A",  rwA,   32'd0);
            check("reset: x1 unchanged",     x1A,   32'd2);
            check("reset: mem[0] still 0",   memB0, 32'd0);
        end

        // ---- release: both must run normally again ----
        rst = 0;
        repeat (6) begin @(posedge clk); #1; end
        check("after reset: mem[0] written again", memB0, 32'h55);
        guard = 0;
        while (x1A !== 32'd1 && guard < 10) begin @(posedge clk); #1; guard = guard + 1; end
        check("after reset: x1 written again", x1A, 32'd1);

        $display("");
        if (errors != 0) $fatal(1, "%0d of %0d checks failed", errors, total);
        $display("PASS: %0d checks, mid-run reset commits nothing", total);
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end

endmodule
