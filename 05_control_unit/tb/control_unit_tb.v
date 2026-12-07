`timescale 1ns/1ps

// Full control unit test: real assembled RV32I instructions go through
// InstrDecoder (04_decoder_immgen) and ControlUnit, and every control signal is checked.
// Includes the ADDI pitfall: `addi x1,x0,-1024` has inst[30] = 1 (it is part
// of the immediate) and must still be ADD, never SUB.
module ControlUnit_tb;

    reg  [31:0] inst;
    wire [6:0]  opcode, funct7;
    wire [4:0]  rd, rs1, rs2;
    wire [2:0]  funct3;

    wire        reg_write, alu_src_b, mem_read, mem_write, branch, jump, jalr;
    wire [1:0]  alu_src_a, result_src;
    wire [2:0]  imm_sel;
    wire [3:0]  alu_ctrl;

    integer passed = 0;
    integer total  = 0;
    integer errors = 0;

    InstrDecoder dec(
        .inst(inst), .opcode(opcode), .rd(rd), .funct3(funct3),
        .rs1(rs1), .rs2(rs2), .funct7(funct7)
    );

    ControlUnit dut(
        .opcode(opcode), .funct3(funct3), .funct7(funct7),
        .reg_write(reg_write), .alu_src_a(alu_src_a), .alu_src_b(alu_src_b),
        .imm_sel(imm_sel), .alu_ctrl(alu_ctrl), .mem_read(mem_read),
        .mem_write(mem_write), .result_src(result_src),
        .branch(branch), .jump(jump), .jalr(jalr)
    );

    task check;
        input [31:0] test_inst;
        input        e_reg_write;
        input [1:0]  e_alu_src_a;
        input        e_alu_src_b;
        input [2:0]  e_imm_sel;
        input [3:0]  e_alu_ctrl;
        input        e_mem_read;
        input        e_mem_write;
        input [1:0]  e_result_src;
        input        e_branch;
        input        e_jump;
        input        e_jalr;
    begin
        inst = test_inst;
        #1;
        total = total + 1;
        if (reg_write === e_reg_write && alu_src_a === e_alu_src_a &&
            alu_src_b === e_alu_src_b && imm_sel === e_imm_sel &&
            alu_ctrl === e_alu_ctrl && mem_read === e_mem_read &&
            mem_write === e_mem_write && result_src === e_result_src &&
            branch === e_branch && jump === e_jump && jalr === e_jalr) begin
            passed = passed + 1;
            $display("PASS: inst=%h", test_inst);
        end else begin
            errors = errors + 1;
            $display("FAIL: inst=%h", test_inst);
            $display("  got      rw=%b a=%b b=%b imm=%b alu=%b mr=%b mw=%b rs=%b br=%b j=%b jr=%b",
                     reg_write, alu_src_a, alu_src_b, imm_sel, alu_ctrl, mem_read,
                     mem_write, result_src, branch, jump, jalr);
            $display("  expected rw=%b a=%b b=%b imm=%b alu=%b mr=%b mw=%b rs=%b br=%b j=%b jr=%b",
                     e_reg_write, e_alu_src_a, e_alu_src_b, e_imm_sel, e_alu_ctrl, e_mem_read,
                     e_mem_write, e_result_src, e_branch, e_jump, e_jalr);
        end
    end
    endtask

    initial begin
        // add gp,ra,sp
        check(32'h002081b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // sub gp,ra,sp
        check(32'h402081b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0001, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // and gp,ra,sp
        check(32'h0020f1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0010, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // or gp,ra,sp
        check(32'h0020e1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0011, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // xor gp,ra,sp
        check(32'h0020c1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0100, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // sll gp,ra,sp
        check(32'h002091b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0101, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // srl gp,ra,sp
        check(32'h0020d1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0110, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // sra gp,ra,sp
        check(32'h4020d1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b0111, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // slt gp,ra,sp
        check(32'h0020a1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b1000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // sltu gp,ra,sp
        check(32'h0020b1b3, 1'b1, 2'b00, 1'b0, 3'b000, 4'b1001, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // addi ra,zero,10
        check(32'h00a00093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // addi ra,zero,-1024
        check(32'hc0000093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // andi ra,sp,255
        check(32'h0ff17093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0010, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // ori ra,sp,255
        check(32'h0ff16093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0011, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // xori ra,sp,-1
        check(32'hfff14093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0100, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // slti ra,sp,-1024
        check(32'hc0012093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b1000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // sltiu ra,sp,5
        check(32'h00513093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b1001, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // slli ra,sp,0x3
        check(32'h00311093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0101, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // srli ra,sp,0x3
        check(32'h00315093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0110, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // srai ra,sp,0x3
        check(32'h40315093, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0111, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // lw t0,8(sp)
        check(32'h00812283, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0);

        // sw t0,12(sp)
        check(32'h00512623, 1'b0, 2'b00, 1'b1, 3'b010, 4'b0000, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // ---- byte / halfword loads and stores (encodings from GNU as, -march=rv32i)
        // lb t0,8(sp)
        check(32'h00810283, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0);

        // lh t0,8(sp)
        check(32'h00811283, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0);

        // lbu t0,8(sp)
        check(32'h00814283, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0);

        // lhu t0,8(sp)
        check(32'h00815283, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b1, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0);

        // sb t0,12(sp)
        check(32'h00510623, 1'b0, 2'b00, 1'b1, 3'b010, 4'b0000, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // sh t0,12(sp)
        check(32'h00511623, 1'b0, 2'b00, 1'b1, 3'b010, 4'b0000, 1'b0, 1'b1, 2'b00, 1'b0, 1'b0, 1'b0);

        // ---- loads / stores that are not RV32I: NOP (nothing written, no memory access)
        // ld t0,8(sp)   (RV64, funct3 = 011)
        check(32'h00813283, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // ld t0,0(ra)
        check(32'h0000b283, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // lwu t0,8(sp)  (RV64, funct3 = 110)
        check(32'h00816283, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // load with funct3 = 111 (reserved)
        check(32'h00817283, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // sd t0,12(sp)  (RV64, funct3 = 011)
        check(32'h00513623, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // store with funct3 = 100 (reserved)
        check(32'h00514623, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // beq ra,sp,68 <.text+0x68>
        check(32'h00208863, 1'b0, 2'b00, 1'b0, 3'b011, 4'b0001, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0);

        // bne ra,sp,6c <.text+0x6c>
        check(32'h00209863, 1'b0, 2'b00, 1'b0, 3'b011, 4'b0001, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0);

        // blt ra,sp,70 <.text+0x70>
        check(32'h0020c863, 1'b0, 2'b00, 1'b0, 3'b011, 4'b1000, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0);

        // bge ra,sp,74 <.text+0x74>
        check(32'h0020d863, 1'b0, 2'b00, 1'b0, 3'b011, 4'b1000, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0);

        // bltu ra,sp,78 <.text+0x78>
        check(32'h0020e863, 1'b0, 2'b00, 1'b0, 3'b011, 4'b1001, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0);

        // bgeu ra,sp,7c <.text+0x7c>
        check(32'h0020f863, 1'b0, 2'b00, 1'b0, 3'b011, 4'b1001, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0);

        // jal ra,870 <.text+0x870>
        check(32'h001000ef, 1'b1, 2'b00, 1'b0, 3'b101, 4'b0000, 1'b0, 1'b0, 2'b10, 1'b0, 1'b1, 1'b0);

        // jalr ra,4(sp)
        check(32'h004100e7, 1'b1, 2'b00, 1'b1, 3'b001, 4'b0000, 1'b0, 1'b0, 2'b10, 1'b0, 1'b0, 1'b1);

        // lui t0,0x12345
        check(32'h123452b7, 1'b1, 2'b10, 1'b1, 3'b100, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // auipc t2,0x80000
        check(32'h80000397, 1'b1, 2'b01, 1'b1, 3'b100, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // ecall
        check(32'h00000073, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // fence iorw,iorw
        check(32'h0ff0000f, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        // Unknown opcodes behave as NOP (all zero)
        check(32'h00000000, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);
        check(32'hFFFFFFFF, 1'b0, 2'b00, 1'b0, 3'b000, 4'b0000, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0);

        $display("");
        $display("========================================");
        $display("ControlUnit Test: %0d/%0d PASSED", passed, total);
        $display("========================================");

        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
