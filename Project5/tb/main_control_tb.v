`timescale 1ns/1ps

// MainControl: one row per opcode from the design table, plus unknown opcodes.
module MainControl_tb;

    reg  [6:0] opcode;
    wire       reg_write, alu_src_b, mem_read, mem_write, branch, jump, jalr;
    wire [1:0] alu_src_a, alu_op, result_src;
    wire [2:0] imm_sel;

    integer passed = 0;
    integer total  = 0;
    integer errors = 0;
    integer k;

    MainControl dut(
        .opcode(opcode),
        .reg_write(reg_write), .alu_src_a(alu_src_a), .alu_src_b(alu_src_b),
        .imm_sel(imm_sel), .alu_op(alu_op), .mem_read(mem_read),
        .mem_write(mem_write), .result_src(result_src),
        .branch(branch), .jump(jump), .jalr(jalr)
    );

    task check;
        input [6:0] op;
        input       e_reg_write;
        input [1:0] e_alu_src_a;
        input       e_alu_src_b;
        input [2:0] e_imm_sel;
        input [1:0] e_alu_op;
        input       e_mem_read;
        input       e_mem_write;
        input [1:0] e_result_src;
        input       e_branch;
        input       e_jump;
        input       e_jalr;
    begin
        opcode = op;
        #1;
        total = total + 1;
        if (reg_write === e_reg_write && alu_src_a === e_alu_src_a &&
            alu_src_b === e_alu_src_b && imm_sel === e_imm_sel &&
            alu_op === e_alu_op && mem_read === e_mem_read &&
            mem_write === e_mem_write && result_src === e_result_src &&
            branch === e_branch && jump === e_jump && jalr === e_jalr) begin
            passed = passed + 1;
            $display("PASS: opcode=%b", op);
        end else begin
            errors = errors + 1;
            $display("FAIL: opcode=%b", op);
            $display("  got      rw=%b a=%b b=%b imm=%b aluop=%b mr=%b mw=%b rs=%b br=%b j=%b jr=%b",
                     reg_write, alu_src_a, alu_src_b, imm_sel, alu_op, mem_read,
                     mem_write, result_src, branch, jump, jalr);
            $display("  expected rw=%b a=%b b=%b imm=%b aluop=%b mr=%b mw=%b rs=%b br=%b j=%b jr=%b",
                     e_reg_write, e_alu_src_a, e_alu_src_b, e_imm_sel, e_alu_op, e_mem_read,
                     e_mem_write, e_result_src, e_branch, e_jump, e_jalr);
        end
    end
    endtask

    // Any opcode that is not one of the 9 supported ones must be a NOP.
    function is_supported;
        input [6:0] op;
        begin
            is_supported = (op == 7'b0110011) || (op == 7'b0010011) ||
                           (op == 7'b0000011) || (op == 7'b0100011) ||
                           (op == 7'b1100011) || (op == 7'b1101111) ||
                           (op == 7'b1100111) || (op == 7'b0110111) ||
                           (op == 7'b0010111);
        end
    endfunction

    initial begin
        //     opcode       rw  a     b   imm    aluop mr  mw  rs    br  j   jr
        check(7'b0110011, 1'b1, 2'b00, 1'b0, 3'b000, 2'b10, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // R-type
        check(7'b0010011, 1'b1, 2'b00, 1'b1, 3'b001, 2'b11, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // I-type ALU
        check(7'b0000011, 1'b1, 2'b00, 1'b1, 3'b001, 2'b00, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0); // LOAD
        check(7'b0100011, 1'b0, 2'b00, 1'b1, 3'b010, 2'b00, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0); // STORE
        check(7'b1100011, 1'b0, 2'b00, 1'b0, 3'b011, 2'b01, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0); // BRANCH
        check(7'b1101111, 1'b1, 2'b00, 1'b0, 3'b101, 2'b00, 1'b0, 1'b0, 2'b10, 1'b0, 1'b1, 1'b0); // JAL
        check(7'b1100111, 1'b1, 2'b00, 1'b1, 3'b001, 2'b00, 1'b0, 1'b0, 2'b10, 1'b0, 1'b0, 1'b1); // JALR
        check(7'b0110111, 1'b1, 2'b10, 1'b1, 3'b100, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // LUI
        check(7'b0010111, 1'b1, 2'b01, 1'b1, 3'b100, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // AUIPC

        // All other 119 opcodes: NOP (includes FENCE 0001111 and SYSTEM 1110011)
        for (k = 0; k < 128; k = k + 1) begin
            if (!is_supported(k[6:0]))
                check(k[6:0], 1'b0, 2'b00, 1'b0, 3'b000, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);
        end

        $display("");
        $display("========================================");
        $display("MainControl Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
