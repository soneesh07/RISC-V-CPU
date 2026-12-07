`timescale 1ns/1ps

// MainControl: one row per opcode from the design table, plus unknown opcodes.
// funct3 only changes the result for loads and stores:
//   LOAD  : funct3 000 001 010 100 101 are valid (LB LH LW LBU LHU), the other 3 are NOPs
//   STORE : funct3 000 001 010 are valid (SB SH SW), the other 5 are NOPs
// For all other opcodes funct3 must make no difference.
module MainControl_tb;

    reg  [6:0] opcode;
    reg  [2:0] funct3;
    wire       reg_write, alu_src_b, mem_read, mem_write, branch, jump, jalr;
    wire [1:0] alu_src_a, alu_op, result_src;
    wire [2:0] imm_sel;

    integer passed = 0;
    integer total  = 0;
    integer errors = 0;
    integer k, f;

    MainControl dut(
        .opcode(opcode), .funct3(funct3),
        .reg_write(reg_write), .alu_src_a(alu_src_a), .alu_src_b(alu_src_b),
        .imm_sel(imm_sel), .alu_op(alu_op), .mem_read(mem_read),
        .mem_write(mem_write), .result_src(result_src),
        .branch(branch), .jump(jump), .jalr(jalr)
    );

    task check;
        input [6:0] op;
        input [2:0] f3;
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
        opcode = op; funct3 = f3;
        #1;
        total = total + 1;
        if (reg_write === e_reg_write && alu_src_a === e_alu_src_a &&
            alu_src_b === e_alu_src_b && imm_sel === e_imm_sel &&
            alu_op === e_alu_op && mem_read === e_mem_read &&
            mem_write === e_mem_write && result_src === e_result_src &&
            branch === e_branch && jump === e_jump && jalr === e_jalr) begin
            passed = passed + 1;
            $display("PASS: opcode=%b funct3=%b", op, f3);
        end else begin
            errors = errors + 1;
            $display("FAIL: opcode=%b funct3=%b", op, f3);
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

    // The same signals as the NOP row: everything 0.
    task check_nop;
        input [6:0] op;
        input [2:0] f3;
    begin
        check(op, f3, 1'b0, 2'b00, 1'b0, 3'b000, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);
    end
    endtask

    // LOAD / STORE rows (valid funct3), so they can be reused in the loops
    task check_load;
        input [2:0] f3;
    begin
        check(7'b0000011, f3, 1'b1, 2'b00, 1'b1, 3'b001, 2'b00, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0);
    end
    endtask

    task check_store;
        input [2:0] f3;
    begin
        check(7'b0100011, f3, 1'b0, 2'b00, 1'b1, 3'b010, 2'b00, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);
    end
    endtask

    initial begin
        //     opcode       f3      rw  a     b   imm    aluop mr  mw  rs    br  j   jr
        check(7'b0110011, 3'b000, 1'b1, 2'b00, 1'b0, 3'b000, 2'b10, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // R-type
        check(7'b0010011, 3'b000, 1'b1, 2'b00, 1'b1, 3'b001, 2'b11, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // I-type ALU
        check(7'b0000011, 3'b010, 1'b1, 2'b00, 1'b1, 3'b001, 2'b00, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0); // LW
        check(7'b0100011, 3'b010, 1'b0, 2'b00, 1'b1, 3'b010, 2'b00, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0); // SW
        check(7'b1100011, 3'b000, 1'b0, 2'b00, 1'b0, 3'b011, 2'b01, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0); // BRANCH
        check(7'b1101111, 3'b000, 1'b1, 2'b00, 1'b0, 3'b101, 2'b00, 1'b0, 1'b0, 2'b10, 1'b0, 1'b1, 1'b0); // JAL
        check(7'b1100111, 3'b000, 1'b1, 2'b00, 1'b1, 3'b001, 2'b00, 1'b0, 1'b0, 2'b10, 1'b0, 1'b0, 1'b1); // JALR
        check(7'b0110111, 3'b000, 1'b1, 2'b10, 1'b1, 3'b100, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // LUI
        check(7'b0010111, 3'b000, 1'b1, 2'b01, 1'b1, 3'b100, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // AUIPC

        // LOAD with every funct3: LB LH LW LBU LHU work, 011 110 111 are NOPs
        check_load(3'b000);       // LB
        check_load(3'b001);       // LH
        check_load(3'b010);       // LW
        check_nop(7'b0000011, 3'b011);   // LD (RV64)
        check_load(3'b100);       // LBU
        check_load(3'b101);       // LHU
        check_nop(7'b0000011, 3'b110);   // LWU (RV64)
        check_nop(7'b0000011, 3'b111);

        // STORE with every funct3: SB SH SW work, the other five are NOPs
        check_store(3'b000);      // SB
        check_store(3'b001);      // SH
        check_store(3'b010);      // SW
        check_nop(7'b0100011, 3'b011);   // SD (RV64)
        check_nop(7'b0100011, 3'b100);
        check_nop(7'b0100011, 3'b101);
        check_nop(7'b0100011, 3'b110);
        check_nop(7'b0100011, 3'b111);

        // The other 7 supported opcodes: funct3 must make no difference
        for (f = 0; f < 8; f = f + 1) begin
            check(7'b0110011, f[2:0], 1'b1, 2'b00, 1'b0, 3'b000, 2'b10, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // R-type
            check(7'b0010011, f[2:0], 1'b1, 2'b00, 1'b1, 3'b001, 2'b11, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // I-type ALU
            check(7'b1100011, f[2:0], 1'b0, 2'b00, 1'b0, 3'b011, 2'b01, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0); // BRANCH
            check(7'b1101111, f[2:0], 1'b1, 2'b00, 1'b0, 3'b101, 2'b00, 1'b0, 1'b0, 2'b10, 1'b0, 1'b1, 1'b0); // JAL
            check(7'b1100111, f[2:0], 1'b1, 2'b00, 1'b1, 3'b001, 2'b00, 1'b0, 1'b0, 2'b10, 1'b0, 1'b0, 1'b1); // JALR
            check(7'b0110111, f[2:0], 1'b1, 2'b10, 1'b1, 3'b100, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // LUI
            check(7'b0010111, f[2:0], 1'b1, 2'b01, 1'b1, 3'b100, 2'b00, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0); // AUIPC
        end

        // All other 119 opcodes: NOP for funct3 = 000 and 111
        // (includes FENCE 0001111 and SYSTEM 1110011)
        for (k = 0; k < 128; k = k + 1) begin
            if (!is_supported(k[6:0])) begin
                check_nop(k[6:0], 3'b000);
                check_nop(k[6:0], 3'b111);
            end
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
