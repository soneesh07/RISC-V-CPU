`timescale 1ns/1ps

// AluControl: explicit table of the expected alu_ctrl for every supported
// instruction, plus "don't care" bits swept with funct7 values that must not
// change the result.
module AluControl_tb;

    reg  [1:0] alu_op;
    reg  [2:0] funct3;
    reg  [6:0] funct7;
    wire [3:0] alu_ctrl;

    integer passed = 0;
    integer total  = 0;
    integer errors = 0;
    integer f3, f7;

    localparam ADD  = 4'b0000, SUB  = 4'b0001, AND_ = 4'b0010, OR_  = 4'b0011,
               XOR_ = 4'b0100, SLL  = 4'b0101, SRL  = 4'b0110, SRA  = 4'b0111,
               SLT  = 4'b1000, SLTU = 4'b1001;

    AluControl dut(
        .alu_op(alu_op),
        .funct3(funct3),
        .funct7(funct7),
        .alu_ctrl(alu_ctrl)
    );

    task check;
        input [1:0] op;
        input [2:0] f3_in;
        input [6:0] f7_in;
        input [3:0] expected;
    begin
        alu_op = op; funct3 = f3_in; funct7 = f7_in;
        #1;
        total = total + 1;
        if (alu_ctrl === expected) begin
            passed = passed + 1;
            $display("PASS: alu_op=%b funct3=%b funct7=%b alu_ctrl=%b", op, f3_in, f7_in, alu_ctrl);
        end else begin
            errors = errors + 1;
            $display("FAIL: alu_op=%b funct3=%b funct7=%b got=%b expected=%b",
                     op, f3_in, f7_in, alu_ctrl, expected);
        end
    end
    endtask

    initial begin

        // ---- alu_op = 00: always ADD, whatever funct3/funct7 are ----
        for (f3 = 0; f3 < 8; f3 = f3 + 1) begin
            check(2'b00, f3[2:0], 7'b0000000, ADD);
            check(2'b00, f3[2:0], 7'b0100000, ADD);
            check(2'b00, f3[2:0], 7'b1111111, ADD);
        end

        // ---- alu_op = 01: branches ----
        check(2'b01, 3'b000, 7'b0000000, SUB);   // BEQ
        check(2'b01, 3'b001, 7'b0000000, SUB);   // BNE
        check(2'b01, 3'b100, 7'b0000000, SLT);   // BLT
        check(2'b01, 3'b101, 7'b0000000, SLT);   // BGE
        check(2'b01, 3'b110, 7'b0000000, SLTU);  // BLTU
        check(2'b01, 3'b111, 7'b0000000, SLTU);  // BGEU
        // funct7 bits in a branch are immediate bits and must not matter
        check(2'b01, 3'b000, 7'b0100000, SUB);
        check(2'b01, 3'b100, 7'b1111111, SLT);
        check(2'b01, 3'b110, 7'b0100000, SLTU);
        // invalid branch funct3 values fall back to ADD
        check(2'b01, 3'b010, 7'b0000000, ADD);
        check(2'b01, 3'b011, 7'b0000000, ADD);

        // ---- alu_op = 10: R-type ----
        check(2'b10, 3'b000, 7'b0000000, ADD);   // ADD
        check(2'b10, 3'b000, 7'b0100000, SUB);   // SUB
        check(2'b10, 3'b001, 7'b0000000, SLL);   // SLL
        check(2'b10, 3'b010, 7'b0000000, SLT);   // SLT
        check(2'b10, 3'b011, 7'b0000000, SLTU);  // SLTU
        check(2'b10, 3'b100, 7'b0000000, XOR_);  // XOR
        check(2'b10, 3'b101, 7'b0000000, SRL);   // SRL
        check(2'b10, 3'b101, 7'b0100000, SRA);   // SRA
        check(2'b10, 3'b110, 7'b0000000, OR_);   // OR
        check(2'b10, 3'b111, 7'b0000000, AND_);  // AND

        // ---- alu_op = 11: I-type ALU ----
        // ADDI must be ADD for EVERY funct7 value: inst[30] is part of the immediate.
        for (f7 = 0; f7 < 128; f7 = f7 + 1)
            check(2'b11, 3'b000, f7[6:0], ADD);
        // SLTI, SLTIU, XORI, ORI, ANDI, SLLI ignore funct7 bit 5 too
        check(2'b11, 3'b001, 7'b0000000, SLL);
        check(2'b11, 3'b001, 7'b0100000, SLL);
        check(2'b11, 3'b010, 7'b0000000, SLT);
        check(2'b11, 3'b010, 7'b0100000, SLT);
        check(2'b11, 3'b011, 7'b0000000, SLTU);
        check(2'b11, 3'b011, 7'b0100000, SLTU);
        check(2'b11, 3'b100, 7'b0000000, XOR_);
        check(2'b11, 3'b100, 7'b0100000, XOR_);
        check(2'b11, 3'b110, 7'b0000000, OR_);
        check(2'b11, 3'b110, 7'b0100000, OR_);
        check(2'b11, 3'b111, 7'b0000000, AND_);
        check(2'b11, 3'b111, 7'b0100000, AND_);
        // SRLI vs SRAI: funct7 bit 5 decides
        check(2'b11, 3'b101, 7'b0000000, SRL);
        check(2'b11, 3'b101, 7'b0100000, SRA);

        $display("");
        $display("========================================");
        $display("AluControl Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
