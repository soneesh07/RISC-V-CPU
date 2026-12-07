`timescale 1ns/1ps

// Testbench for InstrDecoder.
// Part 1: synthetic patterns (every field different, all zeros, all ones).
// Part 2: real instructions assembled with the GNU RISC-V assembler.
//         In S/B/U/J formats some fields hold immediate bits, so the
//         decoder just reports the raw bits at each position.
module InstrDecoder_tb;

    reg  [31:0] inst;
    wire [6:0]  opcode;
    wire [4:0]  rd;
    wire [2:0]  funct3;
    wire [4:0]  rs1;
    wire [4:0]  rs2;
    wire [6:0]  funct7;

    integer passed = 0;
    integer total  = 0;
    integer errors = 0;

    InstrDecoder dut(
        .inst(inst),
        .opcode(opcode),
        .rd(rd),
        .funct3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .funct7(funct7)
    );

    task check;
        input [31:0] test_inst;
        input [6:0]  exp_opcode;
        input [4:0]  exp_rd;
        input [2:0]  exp_funct3;
        input [4:0]  exp_rs1;
        input [4:0]  exp_rs2;
        input [6:0]  exp_funct7;
    begin
        inst = test_inst;
        #1;
        total = total + 1;

        if (opcode == exp_opcode && rd == exp_rd && funct3 == exp_funct3 &&
            rs1 == exp_rs1 && rs2 == exp_rs2 && funct7 == exp_funct7) begin
            passed = passed + 1;
            $display("PASS: instruction = %h", test_inst);
        end else begin
            errors = errors + 1;
            $display("FAIL: instruction = %h", test_inst);
            $display("  opcode : got %b expected %b", opcode, exp_opcode);
            $display("  rd     : got %d expected %d", rd, exp_rd);
            $display("  funct3 : got %b expected %b", funct3, exp_funct3);
            $display("  rs1    : got %d expected %d", rs1, exp_rs1);
            $display("  rs2    : got %d expected %d", rs2, exp_rs2);
            $display("  funct7 : got %b expected %b", funct7, exp_funct7);
        end
    end
    endtask

    initial begin

        // ---------------- Part 1: synthetic patterns ----------------
        check(32'b0000000_00001_00010_000_00011_0110011, 7'b0110011, 5'b00011, 3'b000, 5'b00010, 5'b00001, 7'b0000000);
        check(32'b0100000_00101_01001_111_10110_0010011, 7'b0010011, 5'b10110, 3'b111, 5'b01001, 5'b00101, 7'b0100000);
        check(32'b1010101_11001_00111_101_10010_1100011, 7'b1100011, 5'b10010, 3'b101, 5'b00111, 5'b11001, 7'b1010101);
        check(32'b0, 7'b0000000, 5'b00000, 3'b000, 5'b00000, 5'b00000, 7'b0000000);
        check(32'hFFFFFFFF, 7'b1111111, 5'b11111, 3'b111, 5'b11111, 5'b11111, 7'b1111111);

        // ---------------- Part 2: real instructions ----------------
        // addi x1,x0,10
        check(32'h00a00093, 7'b0010011, 5'd1, 3'b000, 5'd0, 5'd10, 7'b0000000);

        // add x3,x1,x2
        check(32'h002081b3, 7'b0110011, 5'd3, 3'b000, 5'd1, 5'd2, 7'b0000000);

        // sub x3,x1,x2
        check(32'h402081b3, 7'b0110011, 5'd3, 3'b000, 5'd1, 5'd2, 7'b0100000);

        // srai x4,x5,3
        check(32'h4032d213, 7'b0010011, 5'd4, 3'b101, 5'd5, 5'd3, 7'b0100000);

        // lw x5,8(x2)
        check(32'h00812283, 7'b0000011, 5'd5, 3'b010, 5'd2, 5'd8, 7'b0000000);

        // sw x5,12(x2)
        check(32'h00512623, 7'b0100011, 5'd12, 3'b010, 5'd2, 5'd5, 7'b0000000);

        // beq x1,x2,+16
        check(32'h00208863, 7'b1100011, 5'd16, 3'b000, 5'd1, 5'd2, 7'b0000000);

        // lui x5,0x12345
        check(32'h123452b7, 7'b0110111, 5'd5, 3'b101, 5'd8, 5'd3, 7'b0001001);

        // jal x0,-4
        check(32'hffdff06f, 7'b1101111, 5'd0, 3'b111, 5'd31, 5'd29, 7'b1111111);

        // jalr x1,4(x2)
        check(32'h004100e7, 7'b1100111, 5'd1, 3'b000, 5'd2, 5'd4, 7'b0000000);

        $display("");
        $display("========================================");
        $display("InstrDecoder Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
