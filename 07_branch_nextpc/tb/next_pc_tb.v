`timescale 1ns/1ps
// NextPc: normal, taken/not-taken branch, JAL, JALR (bit 0 cleared), wrap-around.
// Immediates and PCs match real assembled instructions from the 04_decoder_immgen/5 tests.
module NextPc_tb;

    reg  [31:0] pc, imm, alu_out;
    reg         branch_taken, jump, jalr;
    wire [31:0] pc_plus4, next_pc;

    integer total = 0, errors = 0;

    NextPc dut(.pc(pc), .imm(imm), .alu_out(alu_out), .branch_taken(branch_taken),
               .jump(jump), .jalr(jalr), .pc_plus4(pc_plus4), .next_pc(next_pc));

    task check;
        input [31:0]  e_next;
        input [31:0]  e_plus4;
        input [255:0] name;
    begin
        #1;
        total = total + 1;
        if (next_pc === e_next && pc_plus4 === e_plus4)
            $display("PASS: %0s next_pc=%h pc_plus4=%h", name, next_pc, pc_plus4);
        else begin
            errors = errors + 1;
            $display("FAIL: %0s got next=%h plus4=%h expected next=%h plus4=%h",
                     name, next_pc, pc_plus4, e_next, e_plus4);
        end
    end
    endtask

    task set;
        input [31:0] p;
        input [31:0] i;
        input [31:0] a;
        input        bt;
        input        j;
        input        jr;
    begin
        pc = p; imm = i; alu_out = a; branch_taken = bt; jump = j; jalr = jr;
    end
    endtask

    initial begin
        //   pc          imm           alu_out     bt jump jalr
        set(32'h0,        32'h10,       32'hdead,  0, 0, 0); check(32'h4,        32'h4,   "normal PC+4");
        set(32'h100,      32'h10,       32'hdead,  0, 0, 0); check(32'h104,      32'h104, "branch NOT taken -> PC+4");
        set(32'h0,        32'h10,       32'hdead,  1, 0, 0); check(32'h10,       32'h4,   "beq +16 taken");
        set(32'h20,       32'hfffffffc, 32'h0,     1, 0, 0); check(32'h1c,       32'h24,  "branch -4 taken");
        set(32'h8,        32'hfffffffc, 32'h0,     0, 1, 0); check(32'h4,        32'hc,   "jal -4 (ffdff06f at pc 8)");
        set(32'h100,      32'h800,      32'h0,     0, 1, 0); check(32'h900,      32'h104, "jal +0x800");
        set(32'h40,       32'h4,        32'h2000,  0, 0, 1); check(32'h2000,     32'h44,  "jalr aligned target");
        set(32'h40,       32'h4,        32'h2001,  0, 0, 1); check(32'h2000,     32'h44,  "jalr clears bit 0");
        set(32'h40,       32'h4,        32'h2003,  0, 0, 1); check(32'h2002,     32'h44,  "jalr only bit 0 cleared");
        set(32'hfffffffc, 32'h0,        32'h0,     0, 0, 0); check(32'h0,        32'h0,   "PC+4 wraps at 2^32");
        set(32'h0,        32'hfffffff8, 32'h0,     1, 0, 0); check(32'hfffffff8, 32'h4,   "branch target wraps below 0");

        $display("");
        $display("========================================");
        $display("NextPc Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
