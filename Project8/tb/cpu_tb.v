`timescale 1ns/1ps
// End-to-end test of Rv32iCpu: runs Project8/tb/test_prog.hex (see test_prog.asm).
// Every register write that the CPU commits is recorded in a shadow register
// file; at the end the shadow registers, the two stored words in data memory
// and the final PC are compared with a software reference model of RV32I.
module Rv32iCpu_tb;

    reg         clk = 0;
    reg         rst = 1;
    wire [31:0] dbg_pc, dbg_instr, dbg_wb;
    wire        dbg_reg_write;
    wire [4:0]  dbg_rd;

    reg  [31:0] shadow   [0:31];
    reg  [31:0] expected [0:31];
    integer i, cycles, total = 0, errors = 0;

    Rv32iCpu #(.PROGRAM("Project8/tb/test_prog.hex")) dut(
        .clk(clk), .rst(rst),
        .dbg_pc(dbg_pc), .dbg_instr(dbg_instr),
        .dbg_reg_write(dbg_reg_write), .dbg_rd(dbg_rd), .dbg_wb(dbg_wb)
    );

    always #5 clk = ~clk;

    task check;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] name;
    begin
        total = total + 1;
        if (got === exp) $display("PASS: %0s = %h", name, got);
        else begin
            errors = errors + 1;
            $display("FAIL: %0s got=%h expected=%h", name, got, exp);
        end
    end
    endtask

    initial begin
        for (i = 0; i < 32; i = i + 1) shadow[i] = 32'h0;
        expected[0] = 32'h00000000;
        expected[1] = 32'h0000000a;
        expected[2] = 32'h00000014;
        expected[3] = 32'h0000001e;
        expected[4] = 32'h0000000a;
        expected[5] = 32'h00000000;
        expected[6] = 32'h0000001e;
        expected[7] = 32'h0000001e;
        expected[8] = 32'h00000050;
        expected[9] = 32'h00000014;
        expected[10] = 32'hfffffff0;
        expected[11] = 32'hfffffffc;
        expected[12] = 32'h00000001;
        expected[13] = 32'h00000000;
        expected[14] = 32'h12345000;
        expected[15] = 32'h0000103c;
        expected[16] = 32'h00000100;
        expected[17] = 32'h0000001e;
        expected[18] = 32'h12345000;
        expected[19] = 32'h00000000;
        expected[20] = 32'h00000007;
        expected[21] = 32'h00000008;
        expected[22] = 32'h00000098;
        expected[23] = 32'h00000005;
        expected[24] = 32'h000000ac;
        expected[25] = 32'h000000a8;
        expected[26] = 32'h0000002a;
        expected[27] = 32'h000000bd;
        expected[28] = 32'h000000b8;
        expected[29] = 32'h0000004d;
        expected[30] = 32'h00000000;
        expected[31] = 32'h0000000f;

        // reset for a few clock edges
        repeat (3) @(posedge clk);
        #1 rst = 0;

        for (cycles = 0; cycles < 61; cycles = cycles + 1) begin
            @(negedge clk);   // control/datapath signals are stable mid-cycle
            if (dbg_reg_write && dbg_rd != 5'd0) shadow[dbg_rd] = dbg_wb;
            @(posedge clk);
        end
        #1;

        for (i = 0; i < 32; i = i + 1) begin
            total = total + 1;
            if (shadow[i] === expected[i]) $display("PASS: x%0d = %h", i, shadow[i]);
            else begin
                errors = errors + 1;
                $display("FAIL: x%0d got=%h expected=%h", i, shadow[i], expected[i]);
            end
        end

        check({dut.dmem.mem[32'h103], dut.dmem.mem[32'h102], dut.dmem.mem[32'h101], dut.dmem.mem[32'h100]}, 32'h0000001e, "mem[0x100] (sw x3)");
        check({dut.dmem.mem[32'h107], dut.dmem.mem[32'h106], dut.dmem.mem[32'h105], dut.dmem.mem[32'h104]}, 32'h12345000, "mem[0x104] (sw x14)");
        check(dbg_pc, 32'h000000d4, "final PC (halt loop)");

        $display("");
        $display("========================================");
        $display("Rv32iCpu Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
