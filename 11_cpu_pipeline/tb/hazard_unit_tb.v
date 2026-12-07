`timescale 1ns/1ps
// Part 14, Step 3: HazardUnit, exhaustive over mem_read, rd, rs1, rs2 and 4 opcode classes.
module HazardUnit_tb;
    reg        mr;
    reg [4:0]  rd, rs1, rs2;
    reg [6:0]  op;
    wire       stall;
    reg        exp;
    integer    a, b, c, d, k, errors = 0, total = 0;

    HazardUnit dut(.id_ex_mem_read(mr), .id_ex_rd(rd), .id_opcode(op),
                   .id_rs1(rs1), .id_rs2(rs2), .stall(stall));

    // opcode classes: 0 R-type (rs1+rs2), 1 I-type/load/jalr (rs1), 2 store/branch (rs1+rs2), 3 LUI/AUIPC/JAL (none)
    function [6:0] opc(input integer cls);
        case (cls)
            0: opc = 7'b0110011;
            1: opc = 7'b0000011;
            2: opc = 7'b1100011;
            default: opc = 7'b1101111;
        endcase
    endfunction

    initial begin
        for (k = 0; k < 4; k = k + 1)
        for (a = 0; a < 2; a = a + 1)
        for (b = 0; b < 32; b = b + 1)
        for (c = 0; c < 32; c = c + 1)
        for (d = 0; d < 32; d = d + 1) begin
            mr = a; rd = b; rs1 = c; rs2 = d; op = opc(k);
            #1;
            exp = 0;
            if (mr && rd != 0) begin
                if ((k != 3) && rd == rs1) exp = 1;
                if ((k == 0 || k == 2) && rd == rs2) exp = 1;
            end
            total = total + 1;
            if (stall !== exp) begin
                errors = errors + 1;
                if (errors < 10) $display("FAIL cls=%0d mr=%0d rd=%0d rs1=%0d rs2=%0d: stall=%b exp=%b", k, mr, rd, rs1, rs2, stall, exp);
            end
        end
        if (errors != 0) $fatal(1, "%0d of %0d vectors failed", errors, total);
        $display("PASS: %0d vectors", total);
        $finish;
    end
endmodule
