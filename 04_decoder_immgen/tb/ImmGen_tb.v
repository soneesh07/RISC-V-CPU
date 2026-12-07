`timescale 1ns/1ps

// Testbench for ImmGen.
// Part 1: real instructions assembled with the GNU RISC-V assembler
//         (edge values: max positive, most negative, negative one, ...).
// Part 2: encode-and-recover. Functions below build an instruction from a
//         chosen immediate using the field layout in the RISC-V spec,
//         with random garbage in all non-immediate bits. ImmGen must return
//         the chosen immediate, which catches any swapped or missing bit.
// Part 3: unused imm_sel values must give 0.
module ImmGen_tb;

    reg  [31:0] inst;
    reg  [2:0]  imm_sel;
    wire [31:0] imm;

    integer passed = 0;
    integer total  = 0;
    integer errors = 0;
    integer seed   = 32'h1234ABCD;
    integer n;

    ImmGen dut(
        .inst(inst),
        .imm_sel(imm_sel),
        .imm(imm)
    );

    task check;
        input [31:0] test_inst;
        input [2:0]  test_sel;
        input [31:0] expected;
    begin
        inst = test_inst;
        imm_sel = test_sel;
        #1;
        total = total + 1;
        if (imm === expected) begin
            passed = passed + 1;
            $display("PASS: sel=%b inst=%h imm=%h", test_sel, test_inst, imm);
        end else begin
            errors = errors + 1;
            $display("FAIL: sel=%b inst=%h got=%h expected=%h", test_sel, test_inst, imm, expected);
        end
    end
    endtask

    // ---- encoders written from the spec's field tables ----
    function [31:0] enc_i;  // imm[11:0] -> inst[31:20]
        input [31:0] v; input [31:0] g;
        enc_i = {v[11:0], g[19:0]};
    endfunction

    function [31:0] enc_s;  // imm[11:5] -> [31:25], imm[4:0] -> [11:7]
        input [31:0] v; input [31:0] g;
        enc_s = {v[11:5], g[24:12], v[4:0], g[6:0]};
    endfunction

    function [31:0] enc_b;  // imm[12|10:5] -> [31:25], imm[4:1|11] -> [11:7]
        input [31:0] v; input [31:0] g;
        enc_b = {v[12], v[10:5], g[24:12], v[4:1], v[11], g[6:0]};
    endfunction

    function [31:0] enc_u;  // imm[31:12] -> inst[31:12]
        input [31:0] v; input [31:0] g;
        enc_u = {v[31:12], g[11:0]};
    endfunction

    function [31:0] enc_j;  // imm[20|10:1|11|19:12] -> inst[31:12]
        input [31:0] v; input [31:0] g;
        enc_j = {v[20], v[10:1], v[11], v[19:12], g[11:0]};
    endfunction

    reg [31:0] g, r, v;

    initial begin

        // ---------------- Part 1: real instructions ----------------
        // R-type / none
        check(32'hFFFFFFFF, 3'b000, 32'h00000000);

        // I-type: addi x1,x0,10 / addi x1,x0,-1 / addi 2047 / addi -2048
        check(32'h00a00093, 3'b001, 32'd10);
        check(32'hfff00093, 3'b001, 32'hFFFFFFFF);
        check(32'h7ff30293, 3'b001, 32'd2047);
        check(32'h80030293, 3'b001, -32'sd2048);
        // srai x4,x5,3 (imm field includes funct7 bits: 0x403)
        check(32'h4032d213, 3'b001, 32'h00000403);
        // lw x5,8(x2) / lw x5,-2048(x2) / jalr x1,4(x2) / jalr x0,-8(x1)
        check(32'h00812283, 3'b001, 32'd8);
        check(32'h80012283, 3'b001, -32'sd2048);
        check(32'h004100e7, 3'b001, 32'd4);
        check(32'hff808067, 3'b001, -32'sd8);

        // S-type: sw 12 / -4 / 2047 / -2048
        check(32'h00512623, 3'b010, 32'd12);
        check(32'hfe512e23, 3'b010, -32'sd4);
        check(32'h7fff2fa3, 3'b010, 32'd2047);
        check(32'h81ff2023, 3'b010, -32'sd2048);

        // B-type: +16 / -4 / +4094 / -4096 / +2048 / -2 / +2730
        check(32'h00208863, 3'b011, 32'd16);
        check(32'hfe000ee3, 3'b011, -32'sd4);
        check(32'h7e839fe3, 3'b011, 32'd4094);
        check(32'h80839063, 3'b011, -32'sd4096);
        check(32'h0020c0e3, 3'b011, 32'd2048);
        check(32'hfea4ffe3, 3'b011, -32'sd2);
        check(32'h2befe5e3, 3'b011, 32'd2730);

        // U-type: lui 0x12345 / lui 0xFFFFF / auipc 0x80000
        check(32'h123452b7, 3'b100, 32'h12345000);
        check(32'hfffff337, 3'b100, 32'hFFFFF000);
        check(32'h80000397, 3'b100, 32'h80000000);

        // J-type: +2048 / -4 / +1048574 / -1048576 / +0x2AAAA / -0x55556
        check(32'h001000ef, 3'b101, 32'd2048);
        check(32'hffdff06f, 3'b101, -32'sd4);
        check(32'h7ffff0ef, 3'b101, 32'd1048574);
        check(32'h800000ef, 3'b101, -32'sd1048576);
        check(32'h2ab2a2ef, 3'b101, 32'h0002AAAA);
        check(32'haabaa2ef, 3'b101, -32'sd349526);

        // ---------------- Part 2: encode and recover ----------------
        for (n = 0; n < 200; n = n + 1) begin
            g = $random(seed);

            r = $random(seed);                       // I-type: 12-bit signed
            v = {{20{r[11]}}, r[11:0]};
            check(enc_i(v, g), 3'b001, v);

            r = $random(seed);                       // S-type: 12-bit signed
            v = {{20{r[11]}}, r[11:0]};
            check(enc_s(v, g), 3'b010, v);

            r = $random(seed);                       // B-type: 13-bit signed, even
            v = {{19{r[12]}}, r[12:1], 1'b0};
            check(enc_b(v, g), 3'b011, v);

            r = $random(seed);                       // U-type: upper 20 bits
            v = {r[19:0], 12'b0};
            check(enc_u(v, g), 3'b100, v);

            r = $random(seed);                       // J-type: 21-bit signed, even
            v = {{11{r[20]}}, r[20:1], 1'b0};
            check(enc_j(v, g), 3'b101, v);
        end

        // ---------------- Part 3: unused selects ----------------
        check(32'hFFFFFFFF, 3'b110, 32'h00000000);
        check(32'hFFFFFFFF, 3'b111, 32'h00000000);

        $display("");
        $display("========================================");
        $display("ImmGen Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
