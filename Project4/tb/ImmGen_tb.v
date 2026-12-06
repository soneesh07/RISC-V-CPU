`timescale 1ns/1ps

module ImmGen_tb;

    reg [31:0] inst;
    reg [2:0] imm_sel;

    wire [31:0] imm;

    integer passed;
    integer total;

    ImmGen dut(
        .inst(inst),
        .imm_sel(imm_sel),
        .imm(imm)
    );

    task check;
        input [31:0] test_inst;
        input [2:0] test_sel;
        input [31:0] expected;

        begin
            inst = test_inst;
            imm_sel = test_sel;
            #1;

            total = total + 1;

            if (imm == expected) begin
                passed = passed + 1;
                $display("PASS: sel=%b inst=%h imm=%h",
                         test_sel, test_inst, imm);
            end
            else begin
                $display("FAIL: sel=%b inst=%h",
                         test_sel, test_inst);
                $display("  got      = %h", imm);
                $display("  expected = %h", expected);
            end
        end
    endtask

    initial begin

        passed = 0;
        total = 0;

        // ----------------------------------------
        // R-type / zero
        // imm_sel = 000
        // ----------------------------------------
        check(
            32'hFFFFFFFF,
            3'b000,
            32'h00000000
        );

        // ----------------------------------------
        // I-type
        // imm = 0x001
        // ----------------------------------------
        check(
            32'h00100000,
            3'b001,
            32'h00000001
        );

        // I-type negative
        // imm = -1
        // ----------------------------------------
        check(
            32'hFFF00000,
            3'b001,
            32'hFFFFFFFF
        );

        // ----------------------------------------
        // S-type
        // imm = 0x001
        // ----------------------------------------
        check(
            32'h00000080,
            3'b010,
            32'h00000001
        );

        // S-type negative
        // imm = -1
        // ----------------------------------------
        check(
            32'hFE000FE0,
            3'b010,
            32'hFFFFFFFF
        );

        // ----------------------------------------
        // B-type
        // imm = 2
        // ----------------------------------------
        check(
            32'h00000100,
            3'b011,
            32'h00000002
        );

        // B-type negative
        // imm = -2
        // ----------------------------------------
        check(
            32'hFE000F80,
            3'b011,
            32'hFFFFFFFE
        );

        // ----------------------------------------
        // U-type
        // imm = 0x12345000
        // ----------------------------------------
        check(
            32'h12345000,
            3'b100,
            32'h12345000
        );

        // ----------------------------------------
        // J-type
        // imm = 2
        // ----------------------------------------
        check(
            32'h00200000,
            3'b101,
            32'h00000002
        );

        // J-type negative
        // imm = -2
        // ----------------------------------------
        check(
        32'hFFFFF000,
        3'b101,
        32'hFFFFFFFE
    );

        $display("");
        $display("========================================");
        $display("ImmGen Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        $finish;
    end

endmodule