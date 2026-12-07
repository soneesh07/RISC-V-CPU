`timescale 1ns/1ps
module ForwardingUnit_tb;
    reg [4:0] rs1, rs2, ex_rd, wb_rd;
    reg ex_we, wb_we;
    wire [1:0] fa, fb;
    integer i, errors = 0;

    ForwardingUnit dut (
        .id_ex_rs1(rs1), .id_ex_rs2(rs2),
        .ex_mem_rd(ex_rd), .ex_mem_reg_write(ex_we),
        .mem_wb_rd(wb_rd), .mem_wb_reg_write(wb_we),
        .forward_a(fa), .forward_b(fb));

    function [1:0] expected(input [4:0] rs);
        begin
            expected = 2'b00;
            if (wb_we && wb_rd != 0 && wb_rd == rs) expected = 2'b01;
            if (ex_we && ex_rd != 0 && ex_rd == rs) expected = 2'b10; // newest wins
        end
    endfunction

    initial begin
        // all rs1, ex_rd, wb_rd, write enables; rs2 = ~rs1
        for (i = 0; i < (1 << 17); i = i + 1) begin
            {ex_we, wb_we, rs1, ex_rd, wb_rd} = i;
            rs2 = ~rs1;
            #1;
            if (fa !== expected(rs1) || fb !== expected(rs2)) errors = errors + 1;
        end
        if (errors != 0) begin
            $display("FAIL: %0d errors", errors);
            $fatal;
        end
        $display("PASS: %0d vectors", i);
        $finish;
    end
endmodule
