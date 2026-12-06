`timescale 1ns/1ps

module Decoder_tb;

    reg [31:0] inst;
    wire [6:0] opcode;
    wire [4:0] rd;
    wire [2:0] func3;
    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [6:0] func7;

    integer passed;
    integer total;

    Decod dut(
        .inst(inst),
        .opcode(opcode),
        .rd(rd),
        .func3(func3),
        .rs1(rs1),
        .rs2(rs2),
        .func7(func7)
    );

    task check;
    input [31:0] test_inst;
    input [6:0] exp_opcode;
    input [4:0] exp_rd;
    input [2:0] exp_funct3;
    input [4:0] exp_rs1;
    input [4:0] exp_rs2;
    input [6:0] exp_funct7;

    begin
        inst = test_inst;
        #1;

        total = total + 1;

        if(opcode == exp_opcode &&
           rd == exp_rd &&
           func3 == exp_funct3 &&
           rs1 == exp_rs1 &&
           rs2 == exp_rs2 &&
           func7 == exp_funct7) begin

            passed = passed + 1;
            $display("PASS: instruction = %h", test_inst);

        end else begin

            $display("FAIL: instruction = %h", test_inst);
            $display("  opcode : got %b expected %b", opcode, exp_opcode);
            $display("  rd     : got %b expected %b", rd, exp_rd);
            $display("  funct3 : got %b expected %b", func3, exp_funct3);
            $display("  rs1    : got %b expected %b", rs1, exp_rs1);
            $display("  rs2    : got %b expected %b", rs2, exp_rs2);
            $display("  funct7 : got %b expected %b", func7, exp_funct7);

        end
    end
    endtask

    initial begin

        passed = 0;
        total  = 0;

        // Test 1
        // 0000000 | 00001 | 00010 | 000 | 00011 | 0110011
        check(
            32'b0000000_00001_00010_000_00011_0110011,
            7'b0110011,
            5'b00011,
            3'b000,
            5'b00010,
            5'b00001,
            7'b0000000
        );

        // Test 2
        // Different value in every field
        check(
            32'b0100000_00101_01001_111_10110_0010011,
            7'b0010011,
            5'b10110,
            3'b111,
            5'b01001,
            5'b00101,
            7'b0100000
        );

        // Test 3
        // All fields have distinctive patterns
        check(
            32'b1010101_11001_00111_101_10010_1100011,
            7'b1100011,
            5'b10010,
            3'b101,
            5'b00111,
            5'b11001,
            7'b1010101
        );

        // Test 4
        // All zeros
        check(
            32'b0,
            7'b0000000,
            5'b00000,
            3'b000,
            5'b00000,
            5'b00000,
            7'b0000000
        );

        // Test 5
        // All ones
        check(
            32'hFFFFFFFF,
            7'b1111111,
            5'b11111,
            3'b111,
            5'b11111,
            5'b11111,
            7'b1111111
        );

        $display("");
        $display("========================================");
        $display("Decoder Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        $finish;
    end

endmodule