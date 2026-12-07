`timescale 1ns/1ps
// Runs five assembled programs (09_assembler_programs/programs/*.hex) on five Rv32iCpu instances in
// parallel. Every committed register write is recorded in a shadow register file; at the
// end all 32 registers, the data-memory words and the final PC are compared with the
// expected values (checked independently: Fibonacci, sum/max, multiplication, sorting,
// byte/halfword loads and stores). The expected values come from the Unicorn RISC-V
// emulator running the GNU-assembled program (see 09_assembler_programs/tools/oracle_check.py).
module Programs_tb;

    reg clk = 0;
    reg rst = 1;
    wire [31:0] pc0, instr0, wb0;
    wire        rw0;
    wire [4:0]  rd0;
    Rv32iCpu #(.PROGRAM("09_assembler_programs/programs/fib.hex")) cpu0(
        .clk(clk), .rst(rst), .dbg_pc(pc0), .dbg_instr(instr0),
        .dbg_reg_write(rw0), .dbg_rd(rd0), .dbg_wb(wb0));
    wire [31:0] pc1, instr1, wb1;
    wire        rw1;
    wire [4:0]  rd1;
    Rv32iCpu #(.PROGRAM("09_assembler_programs/programs/sum_array.hex")) cpu1(
        .clk(clk), .rst(rst), .dbg_pc(pc1), .dbg_instr(instr1),
        .dbg_reg_write(rw1), .dbg_rd(rd1), .dbg_wb(wb1));
    wire [31:0] pc2, instr2, wb2;
    wire        rw2;
    wire [4:0]  rd2;
    Rv32iCpu #(.PROGRAM("09_assembler_programs/programs/mul.hex")) cpu2(
        .clk(clk), .rst(rst), .dbg_pc(pc2), .dbg_instr(instr2),
        .dbg_reg_write(rw2), .dbg_rd(rd2), .dbg_wb(wb2));
    wire [31:0] pc3, instr3, wb3;
    wire        rw3;
    wire [4:0]  rd3;
    Rv32iCpu #(.PROGRAM("09_assembler_programs/programs/bubble_sort.hex")) cpu3(
        .clk(clk), .rst(rst), .dbg_pc(pc3), .dbg_instr(instr3),
        .dbg_reg_write(rw3), .dbg_rd(rd3), .dbg_wb(wb3));
    wire [31:0] pc4, instr4, wb4;
    wire        rw4;
    wire [4:0]  rd4;
    Rv32iCpu #(.PROGRAM("09_assembler_programs/programs/byte_ops.hex")) cpu4(
        .clk(clk), .rst(rst), .dbg_pc(pc4), .dbg_instr(instr4),
        .dbg_reg_write(rw4), .dbg_rd(rd4), .dbg_wb(wb4));

    reg [31:0] shadow   [0:159];   // program k, register r -> index k*32 + r
    reg [31:0] expected [0:159];
    integer i, k, cycles, errors = 0, prog_errors;
    reg [31:0] word;

    always #5 clk = ~clk;

    task check_word;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] name;
    begin
        if (got !== exp) begin
            prog_errors = prog_errors + 1;
            $display("  FAIL: %0s got=%h expected=%h", name, got, exp);
        end
    end
    endtask

    initial begin
        for (i = 0; i < 160; i = i + 1) shadow[i] = 32'h0;
        expected[0] = 32'h00000000;
        expected[1] = 32'h00000000;
        expected[2] = 32'h00000000;
        expected[3] = 32'h00000000;
        expected[4] = 32'h00000000;
        expected[5] = 32'h00000059;
        expected[6] = 32'h00000090;
        expected[7] = 32'h00000090;
        expected[8] = 32'h00000000;
        expected[9] = 32'h00000000;
        expected[10] = 32'h00000037;
        expected[11] = 32'h00000000;
        expected[12] = 32'h00000000;
        expected[13] = 32'h00000000;
        expected[14] = 32'h00000000;
        expected[15] = 32'h00000000;
        expected[16] = 32'h00000000;
        expected[17] = 32'h00000000;
        expected[18] = 32'h00000000;
        expected[19] = 32'h00000000;
        expected[20] = 32'h00000000;
        expected[21] = 32'h00000000;
        expected[22] = 32'h00000000;
        expected[23] = 32'h00000000;
        expected[24] = 32'h00000000;
        expected[25] = 32'h00000000;
        expected[26] = 32'h00000000;
        expected[27] = 32'h00000000;
        expected[28] = 32'h0000022c;
        expected[29] = 32'h0000000b;
        expected[30] = 32'h0000000b;
        expected[31] = 32'h00000000;
        expected[32] = 32'h00000000;
        expected[33] = 32'h00000000;
        expected[34] = 32'h00000000;
        expected[35] = 32'h00000000;
        expected[36] = 32'h00000000;
        expected[37] = 32'h00000008;
        expected[38] = 32'h0000031c;
        expected[39] = 32'h00000006;
        expected[40] = 32'h00000000;
        expected[41] = 32'h00000000;
        expected[42] = 32'h0000001d;
        expected[43] = 32'h00000009;
        expected[44] = 32'h00000000;
        expected[45] = 32'h00000000;
        expected[46] = 32'h00000000;
        expected[47] = 32'h00000000;
        expected[48] = 32'h00000000;
        expected[49] = 32'h00000000;
        expected[50] = 32'h00000000;
        expected[51] = 32'h00000000;
        expected[52] = 32'h00000000;
        expected[53] = 32'h00000000;
        expected[54] = 32'h00000000;
        expected[55] = 32'h00000000;
        expected[56] = 32'h00000000;
        expected[57] = 32'h00000000;
        expected[58] = 32'h00000000;
        expected[59] = 32'h00000000;
        expected[60] = 32'h00000300;
        expected[61] = 32'h00000008;
        expected[62] = 32'h00000000;
        expected[63] = 32'h00000000;
        expected[64] = 32'h00000000;
        expected[65] = 32'h0000001c;
        expected[66] = 32'h00000000;
        expected[67] = 32'h00000000;
        expected[68] = 32'h00000000;
        expected[69] = 32'h000aad1e;
        expected[70] = 32'h00000001;
        expected[71] = 32'h00000000;
        expected[72] = 32'h00000000;
        expected[73] = 32'h00000000;
        expected[74] = 32'h000aad1e;
        expected[75] = 32'h00000000;
        expected[76] = 32'h00000000;
        expected[77] = 32'h00000000;
        expected[78] = 32'h00000000;
        expected[79] = 32'h00000000;
        expected[80] = 32'h00000000;
        expected[81] = 32'h00000000;
        expected[82] = 32'h0000008f;
        expected[83] = 32'h000aad1e;
        expected[84] = 32'h00000000;
        expected[85] = 32'h00000000;
        expected[86] = 32'h00000000;
        expected[87] = 32'h00000000;
        expected[88] = 32'h00000000;
        expected[89] = 32'h00000000;
        expected[90] = 32'h00000000;
        expected[91] = 32'h00000000;
        expected[92] = 32'h00000000;
        expected[93] = 32'h00000000;
        expected[94] = 32'h00000000;
        expected[95] = 32'h00000000;
        expected[96] = 32'h00000000;
        expected[97] = 32'h00000000;
        expected[98] = 32'h00000000;
        expected[99] = 32'h00000000;
        expected[100] = 32'h00000000;
        expected[101] = 32'h00000001;
        expected[102] = 32'hfffffffd;
        expected[103] = 32'hfffffffe;
        expected[104] = 32'h00000000;
        expected[105] = 32'h00000000;
        expected[106] = 32'h00000000;
        expected[107] = 32'h00000000;
        expected[108] = 32'h00000000;
        expected[109] = 32'h00000000;
        expected[110] = 32'h00000000;
        expected[111] = 32'h00000000;
        expected[112] = 32'h00000000;
        expected[113] = 32'h00000000;
        expected[114] = 32'h00000000;
        expected[115] = 32'h00000000;
        expected[116] = 32'h00000000;
        expected[117] = 32'h00000000;
        expected[118] = 32'h00000000;
        expected[119] = 32'h00000000;
        expected[120] = 32'h00000000;
        expected[121] = 32'h00000000;
        expected[122] = 32'h00000000;
        expected[123] = 32'h00000000;
        expected[124] = 32'h00000400;
        expected[125] = 32'h00000404;
        expected[126] = 32'h00000000;
        expected[127] = 32'h00000000;
        expected[128] = 32'h00000000;
        expected[129] = 32'h00000000;
        expected[130] = 32'h00000000;
        expected[131] = 32'h00000000;
        expected[132] = 32'h00000000;
        expected[133] = 32'h0000000d;
        expected[134] = 32'h0000000d;
        expected[135] = 32'h0000070c;
        expected[136] = 32'h00000600;
        expected[137] = 32'h0000a501;
        expected[138] = 32'h00000001;
        expected[139] = 32'hffffffa5;
        expected[140] = 32'hfffffff2;
        expected[141] = 32'hffffff80;
        expected[142] = 32'h000000a5;
        expected[143] = 32'h00000080;
        expected[144] = 32'hffffa501;
        expected[145] = 32'hffff80f2;
        expected[146] = 32'h000080f2;
        expected[147] = 32'hbeef7fff;
        expected[148] = 32'h00007fff;
        expected[149] = 32'hffffbeef;
        expected[150] = 32'hffffffbe;
        expected[151] = 32'h80f2a501;
        expected[152] = 32'ha5a5a5a5;
        expected[153] = 32'h33324921;
        expected[154] = 32'h00000052;
        expected[155] = 32'h00000337;
        expected[156] = 32'h00000048;
        expected[157] = 32'h00000707;
        expected[158] = 32'h00000006;
        expected[159] = 32'h00000700;

        repeat (3) @(posedge clk);
        #1 rst = 0;

        for (cycles = 0; cycles < 400; cycles = cycles + 1) begin
            @(negedge clk);
            if (rw0 && rd0 != 5'd0) shadow[0+rd0] = wb0;
            if (rw1 && rd1 != 5'd0) shadow[32+rd1] = wb1;
            if (rw2 && rd2 != 5'd0) shadow[64+rd2] = wb2;
            if (rw3 && rd3 != 5'd0) shadow[96+rd3] = wb3;
            if (rw4 && rd4 != 5'd0) shadow[128+rd4] = wb4;
            @(posedge clk);
        end
        #1;

        // ---- fib ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[0+i], expected[0+i], "register");
        check_word({cpu0.dmem.mem[32'h203], cpu0.dmem.mem[32'h202], cpu0.dmem.mem[32'h201], cpu0.dmem.mem[32'h200]}, 32'h00000000, "mem[0x200]");
        check_word({cpu0.dmem.mem[32'h207], cpu0.dmem.mem[32'h206], cpu0.dmem.mem[32'h205], cpu0.dmem.mem[32'h204]}, 32'h00000001, "mem[0x204]");
        check_word({cpu0.dmem.mem[32'h20b], cpu0.dmem.mem[32'h20a], cpu0.dmem.mem[32'h209], cpu0.dmem.mem[32'h208]}, 32'h00000001, "mem[0x208]");
        check_word({cpu0.dmem.mem[32'h20f], cpu0.dmem.mem[32'h20e], cpu0.dmem.mem[32'h20d], cpu0.dmem.mem[32'h20c]}, 32'h00000002, "mem[0x20c]");
        check_word({cpu0.dmem.mem[32'h213], cpu0.dmem.mem[32'h212], cpu0.dmem.mem[32'h211], cpu0.dmem.mem[32'h210]}, 32'h00000003, "mem[0x210]");
        check_word({cpu0.dmem.mem[32'h217], cpu0.dmem.mem[32'h216], cpu0.dmem.mem[32'h215], cpu0.dmem.mem[32'h214]}, 32'h00000005, "mem[0x214]");
        check_word({cpu0.dmem.mem[32'h21b], cpu0.dmem.mem[32'h21a], cpu0.dmem.mem[32'h219], cpu0.dmem.mem[32'h218]}, 32'h00000008, "mem[0x218]");
        check_word({cpu0.dmem.mem[32'h21f], cpu0.dmem.mem[32'h21e], cpu0.dmem.mem[32'h21d], cpu0.dmem.mem[32'h21c]}, 32'h0000000d, "mem[0x21c]");
        check_word({cpu0.dmem.mem[32'h223], cpu0.dmem.mem[32'h222], cpu0.dmem.mem[32'h221], cpu0.dmem.mem[32'h220]}, 32'h00000015, "mem[0x220]");
        check_word({cpu0.dmem.mem[32'h227], cpu0.dmem.mem[32'h226], cpu0.dmem.mem[32'h225], cpu0.dmem.mem[32'h224]}, 32'h00000022, "mem[0x224]");
        check_word({cpu0.dmem.mem[32'h22b], cpu0.dmem.mem[32'h22a], cpu0.dmem.mem[32'h229], cpu0.dmem.mem[32'h228]}, 32'h00000037, "mem[0x228]");
        check_word(pc0, 32'h00000034, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: fib (84 instructions)");
        else $display("FAIL: fib (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- sum_array ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[32+i], expected[32+i], "register");
        check_word({cpu1.dmem.mem[32'h303], cpu1.dmem.mem[32'h302], cpu1.dmem.mem[32'h301], cpu1.dmem.mem[32'h300]}, 32'h00000003, "mem[0x300]");
        check_word({cpu1.dmem.mem[32'h307], cpu1.dmem.mem[32'h306], cpu1.dmem.mem[32'h305], cpu1.dmem.mem[32'h304]}, 32'hffffffff, "mem[0x304]");
        check_word({cpu1.dmem.mem[32'h30b], cpu1.dmem.mem[32'h30a], cpu1.dmem.mem[32'h309], cpu1.dmem.mem[32'h308]}, 32'h00000004, "mem[0x308]");
        check_word({cpu1.dmem.mem[32'h30f], cpu1.dmem.mem[32'h30e], cpu1.dmem.mem[32'h30d], cpu1.dmem.mem[32'h30c]}, 32'h00000001, "mem[0x30c]");
        check_word({cpu1.dmem.mem[32'h313], cpu1.dmem.mem[32'h312], cpu1.dmem.mem[32'h311], cpu1.dmem.mem[32'h310]}, 32'h00000005, "mem[0x310]");
        check_word({cpu1.dmem.mem[32'h317], cpu1.dmem.mem[32'h316], cpu1.dmem.mem[32'h315], cpu1.dmem.mem[32'h314]}, 32'h00000009, "mem[0x314]");
        check_word({cpu1.dmem.mem[32'h31b], cpu1.dmem.mem[32'h31a], cpu1.dmem.mem[32'h319], cpu1.dmem.mem[32'h318]}, 32'h00000002, "mem[0x318]");
        check_word({cpu1.dmem.mem[32'h31f], cpu1.dmem.mem[32'h31e], cpu1.dmem.mem[32'h31d], cpu1.dmem.mem[32'h31c]}, 32'h00000006, "mem[0x31c]");
        check_word(pc1, 32'h00000074, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: sum_array (81 instructions)");
        else $display("FAIL: sum_array (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- mul ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[64+i], expected[64+i], "register");
        check_word(pc2, 32'h00000020, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: mul (110 instructions)");
        else $display("FAIL: mul (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- bubble_sort ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[96+i], expected[96+i], "register");
        check_word({cpu3.dmem.mem[32'h403], cpu3.dmem.mem[32'h402], cpu3.dmem.mem[32'h401], cpu3.dmem.mem[32'h400]}, 32'hfffffffd, "mem[0x400]");
        check_word({cpu3.dmem.mem[32'h407], cpu3.dmem.mem[32'h406], cpu3.dmem.mem[32'h405], cpu3.dmem.mem[32'h404]}, 32'hfffffffe, "mem[0x404]");
        check_word({cpu3.dmem.mem[32'h40b], cpu3.dmem.mem[32'h40a], cpu3.dmem.mem[32'h409], cpu3.dmem.mem[32'h408]}, 32'h00000000, "mem[0x408]");
        check_word({cpu3.dmem.mem[32'h40f], cpu3.dmem.mem[32'h40e], cpu3.dmem.mem[32'h40d], cpu3.dmem.mem[32'h40c]}, 32'h00000001, "mem[0x40c]");
        check_word({cpu3.dmem.mem[32'h413], cpu3.dmem.mem[32'h412], cpu3.dmem.mem[32'h411], cpu3.dmem.mem[32'h410]}, 32'h00000005, "mem[0x410]");
        check_word({cpu3.dmem.mem[32'h417], cpu3.dmem.mem[32'h416], cpu3.dmem.mem[32'h415], cpu3.dmem.mem[32'h414]}, 32'h00000007, "mem[0x414]");
        check_word({cpu3.dmem.mem[32'h41b], cpu3.dmem.mem[32'h41a], cpu3.dmem.mem[32'h419], cpu3.dmem.mem[32'h418]}, 32'h00000008, "mem[0x418]");
        check_word({cpu3.dmem.mem[32'h41f], cpu3.dmem.mem[32'h41e], cpu3.dmem.mem[32'h41d], cpu3.dmem.mem[32'h41c]}, 32'h00000009, "mem[0x41c]");
        check_word(pc3, 32'h00000078, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: bubble_sort (252 instructions)");
        else $display("FAIL: bubble_sort (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;
        // ---- byte_ops ----
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[128+i], expected[128+i], "register");
        check_word({cpu4.dmem.mem[32'h603], cpu4.dmem.mem[32'h602], cpu4.dmem.mem[32'h601], cpu4.dmem.mem[32'h600]}, 32'h80f2a501, "mem[0x600]");
        check_word({cpu4.dmem.mem[32'h607], cpu4.dmem.mem[32'h606], cpu4.dmem.mem[32'h605], cpu4.dmem.mem[32'h604]}, 32'hbeef7fff, "mem[0x604]");
        check_word({cpu4.dmem.mem[32'h60b], cpu4.dmem.mem[32'h60a], cpu4.dmem.mem[32'h609], cpu4.dmem.mem[32'h608]}, 32'ha5a5a5a5, "mem[0x608]");
        check_word({cpu4.dmem.mem[32'h623], cpu4.dmem.mem[32'h622], cpu4.dmem.mem[32'h621], cpu4.dmem.mem[32'h620]}, 32'h11223344, "mem[0x620]");
        check_word({cpu4.dmem.mem[32'h627], cpu4.dmem.mem[32'h626], cpu4.dmem.mem[32'h625], cpu4.dmem.mem[32'h624]}, 32'h1122ab44, "mem[0x624]");
        check_word({cpu4.dmem.mem[32'h62b], cpu4.dmem.mem[32'h62a], cpu4.dmem.mem[32'h629], cpu4.dmem.mem[32'h628]}, 32'hbeefab44, "mem[0x628]");
        check_word({cpu4.dmem.mem[32'h62f], cpu4.dmem.mem[32'h62e], cpu4.dmem.mem[32'h62d], cpu4.dmem.mem[32'h62c]}, 32'hbeefab34, "mem[0x62c]");
        check_word({cpu4.dmem.mem[32'h703], cpu4.dmem.mem[32'h702], cpu4.dmem.mem[32'h701], cpu4.dmem.mem[32'h700]}, 32'h33324921, "mem[0x700]");
        check_word({cpu4.dmem.mem[32'h707], cpu4.dmem.mem[32'h706], cpu4.dmem.mem[32'h705], cpu4.dmem.mem[32'h704]}, 32'h2c205256, "mem[0x704]");
        check_word({cpu4.dmem.mem[32'h70b], cpu4.dmem.mem[32'h70a], cpu4.dmem.mem[32'h709], cpu4.dmem.mem[32'h708]}, 32'h454c4c4f, "mem[0x708]");
        check_word({cpu4.dmem.mem[32'h70f], cpu4.dmem.mem[32'h70e], cpu4.dmem.mem[32'h70d], cpu4.dmem.mem[32'h70c]}, 32'h00000048, "mem[0x70c]");
        check_word(pc4, 32'h00000180, "final PC (halt loop)");
        if (prog_errors == 0) $display("PASS: byte_ops (381 instructions)");
        else $display("FAIL: byte_ops (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;

        $display("");
        $display("========================================");
        $display("Programs Test: %0d mismatch(es)", errors);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d mismatch(es)", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
