`timescale 1ns/1ps
// Runs the same 4 programs as 10_computer_io/tb/computer_tb.v (led_count, switch_echo, hello,
// map_probe, embedded below as machine code with the assembly in the comments) on 4
// Rv32iPipelineComputer instances in parallel: the 5-stage pipelined CPU behind the memory map.
// Checked per program: all 32 registers (shadow register file built from the committed
// writes), the RAM words, the final LED value, the ordered log of LED / CONSOLE writes,
// the number of SWITCH reads, and that the halt loop was reached. The expected values are
// the ones of the single-cycle computer test: they were computed with an external RISC-V
// reference (an emulator with a model of the memory map) and typed into the testbench; they
// are not produced by the RTL. The nth word read of SWITCH returns the nth value of that
// program's switch script.
// Difference from computer_tb.v: the pipeline needs more cycles, and its fetch address
// keeps cycling through done, done + 4, done + 8 in the final 'j done' loop (the two younger
// instructions are fetched and flushed each time), so the final-PC check accepts those three.
module PipelineComputer_tb;

    reg clk = 0;
    reg rst = 1;
    localparam [31:0] SWITCH_ADDR = 32'h10000004;

    // ---- led_count
    wire [31:0] pc0, instr0, wb0, led0;
    wire        rw0, lwe0, cwe0;
    wire [4:0]  rd0;
    wire [7:0]  cd0;
    reg  [31:0] sw0 = 32'h00000000;
    integer     swn0 = 0, ln0 = 0;
    reg         rs0;
    Rv32iPipelineComputer c0(
        .clk(clk), .rst(rst), .switches(sw0), .led_out(led0), .led_we(lwe0),
        .console_we(cwe0), .console_data(cd0),
        .dbg_pc(pc0), .dbg_instr(instr0), .dbg_reg_write(rw0), .dbg_rd(rd0), .dbg_wb(wb0));
    // Program 'led_count' (11 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        c0.cpu.imem.mem[0] = 32'h100002b7;  // 0x00: lui x5, 0x10000
        c0.cpu.imem.mem[1] = 32'h00100313;  // 0x04: addi x6, x0, 1
        c0.cpu.imem.mem[2] = 32'h10000393;  // 0x08: addi x7, x0, 256
        c0.cpu.imem.mem[3] = 32'h00000493;  // 0x0c: addi x9, x0, 0
        c0.cpu.imem.mem[4] = 32'h0062a023;  // 0x10: sw x6, 0(x5)
        c0.cpu.imem.mem[5] = 32'h006484b3;  // 0x14: add x9, x9, x6
        c0.cpu.imem.mem[6] = 32'h00131313;  // 0x18: slli x6, x6, 1
        c0.cpu.imem.mem[7] = 32'hfe731ae3;  // 0x1c: bne x6, x7, -12  # -> 0x10
        c0.cpu.imem.mem[8] = 32'h0002a903;  // 0x20: lw x18, 0(x5)
        c0.cpu.imem.mem[9] = 32'h0002a023;  // 0x24: sw x0, 0(x5)
        c0.cpu.imem.mem[10] = 32'h0000006f;  // 0x28: jal x0, 0  # -> 0x28
    end
    reg [31:0] script0 [0:0];
    initial begin
        script0[0] = 32'h00000000;
    end
    always @(swn0) sw0 = script0[(swn0 < 1) ? swn0 : 0];

    // ---- switch_echo
    wire [31:0] pc1, instr1, wb1, led1;
    wire        rw1, lwe1, cwe1;
    wire [4:0]  rd1;
    wire [7:0]  cd1;
    reg  [31:0] sw1 = 32'h00000003;
    integer     swn1 = 0, ln1 = 0;
    reg         rs1;
    Rv32iPipelineComputer c1(
        .clk(clk), .rst(rst), .switches(sw1), .led_out(led1), .led_we(lwe1),
        .console_we(cwe1), .console_data(cd1),
        .dbg_pc(pc1), .dbg_instr(instr1), .dbg_reg_write(rw1), .dbg_rd(rd1), .dbg_wb(wb1));
    // Program 'switch_echo' (11 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        c1.cpu.imem.mem[0] = 32'h100002b7;  // 0x00: lui x5, 0x10000
        c1.cpu.imem.mem[1] = 32'h00000493;  // 0x04: addi x9, x0, 0
        c1.cpu.imem.mem[2] = 32'h0042a303;  // 0x08: lw x6, 4(x5)
        c1.cpu.imem.mem[3] = 32'h00030a63;  // 0x0c: beq x6, x0, 20  # -> 0x20
        c1.cpu.imem.mem[4] = 32'h006484b3;  // 0x10: add x9, x9, x6
        c1.cpu.imem.mem[5] = 32'h00130393;  // 0x14: addi x7, x6, 1
        c1.cpu.imem.mem[6] = 32'h0072a023;  // 0x18: sw x7, 0(x5)
        c1.cpu.imem.mem[7] = 32'hfedff06f;  // 0x1c: jal x0, -20  # -> 0x8
        c1.cpu.imem.mem[8] = 32'h0002a903;  // 0x20: lw x18, 0(x5)
        c1.cpu.imem.mem[9] = 32'h0002a023;  // 0x24: sw x0, 0(x5)
        c1.cpu.imem.mem[10] = 32'h0000006f;  // 0x28: jal x0, 0  # -> 0x28
    end
    reg [31:0] script1 [0:3];
    initial begin
        script1[0] = 32'h00000003;
        script1[1] = 32'h000000a5;
        script1[2] = 32'h0000000f;
        script1[3] = 32'h00000000;
    end
    always @(swn1) sw1 = script1[(swn1 < 4) ? swn1 : 3];

    // ---- hello
    wire [31:0] pc2, instr2, wb2, led2;
    wire        rw2, lwe2, cwe2;
    wire [4:0]  rd2;
    wire [7:0]  cd2;
    reg  [31:0] sw2 = 32'h00000000;
    integer     swn2 = 0, ln2 = 0;
    reg         rs2;
    Rv32iPipelineComputer c2(
        .clk(clk), .rst(rst), .switches(sw2), .led_out(led2), .led_we(lwe2),
        .console_we(cwe2), .console_data(cd2),
        .dbg_pc(pc2), .dbg_instr(instr2), .dbg_reg_write(rw2), .dbg_rd(rd2), .dbg_wb(wb2));
    // Program 'hello' (23 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        c2.cpu.imem.mem[0] = 32'h70000413;  // 0x00: addi x8, x0, 1792
        c2.cpu.imem.mem[1] = 32'h6c6c62b7;  // 0x04: lui x5, 0x6c6c6
        c2.cpu.imem.mem[2] = 32'h54828293;  // 0x08: addi x5, x5, 1352
        c2.cpu.imem.mem[3] = 32'h00542023;  // 0x0c: sw x5, 0(x8)
        c2.cpu.imem.mem[4] = 32'h522032b7;  // 0x10: lui x5, 0x52203
        c2.cpu.imem.mem[5] = 32'hc6f28293;  // 0x14: addi x5, x5, -913
        c2.cpu.imem.mem[6] = 32'h00542223;  // 0x18: sw x5, 4(x8)
        c2.cpu.imem.mem[7] = 32'h493232b7;  // 0x1c: lui x5, 0x49323
        c2.cpu.imem.mem[8] = 32'h35628293;  // 0x20: addi x5, x5, 854
        c2.cpu.imem.mem[9] = 32'h00542423;  // 0x24: sw x5, 8(x8)
        c2.cpu.imem.mem[10] = 32'h000012b7;  // 0x28: lui x5, 0x1
        c2.cpu.imem.mem[11] = 32'ha2128293;  // 0x2c: addi x5, x5, -1503
        c2.cpu.imem.mem[12] = 32'h00542623;  // 0x30: sw x5, 12(x8)
        c2.cpu.imem.mem[13] = 32'h100002b7;  // 0x34: lui x5, 0x10000
        c2.cpu.imem.mem[14] = 32'h00000313;  // 0x38: addi x6, x0, 0
        c2.cpu.imem.mem[15] = 32'h006403b3;  // 0x3c: add x7, x8, x6
        c2.cpu.imem.mem[16] = 32'h0003ce03;  // 0x40: lbu x28, 0(x7)
        c2.cpu.imem.mem[17] = 32'h000e0863;  // 0x44: beq x28, x0, 16  # -> 0x54
        c2.cpu.imem.mem[18] = 32'h01c2a423;  // 0x48: sw x28, 8(x5)
        c2.cpu.imem.mem[19] = 32'h00130313;  // 0x4c: addi x6, x6, 1
        c2.cpu.imem.mem[20] = 32'hfedff06f;  // 0x50: jal x0, -20  # -> 0x3c
        c2.cpu.imem.mem[21] = 32'h00030493;  // 0x54: addi x9, x6, 0
        c2.cpu.imem.mem[22] = 32'h0000006f;  // 0x58: jal x0, 0  # -> 0x58
    end
    reg [31:0] script2 [0:0];
    initial begin
        script2[0] = 32'h00000000;
    end
    always @(swn2) sw2 = script2[(swn2 < 1) ? swn2 : 0];

    // ---- map_probe
    wire [31:0] pc3, instr3, wb3, led3;
    wire        rw3, lwe3, cwe3;
    wire [4:0]  rd3;
    wire [7:0]  cd3;
    reg  [31:0] sw3 = 32'h00000011;
    integer     swn3 = 0, ln3 = 0;
    reg         rs3;
    Rv32iPipelineComputer c3(
        .clk(clk), .rst(rst), .switches(sw3), .led_out(led3), .led_we(lwe3),
        .console_we(cwe3), .console_data(cd3),
        .dbg_pc(pc3), .dbg_instr(instr3), .dbg_reg_write(rw3), .dbg_rd(rd3), .dbg_wb(wb3));
    // Program 'map_probe' (42 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        c3.cpu.imem.mem[0] = 32'h100002b7;  // 0x00: lui x5, 0x10000
        c3.cpu.imem.mem[1] = 32'h60000413;  // 0x04: addi x8, x0, 1536
        c3.cpu.imem.mem[2] = 32'h12345337;  // 0x08: lui x6, 0x12345
        c3.cpu.imem.mem[3] = 32'h67830313;  // 0x0c: addi x6, x6, 1656
        c3.cpu.imem.mem[4] = 32'h00642023;  // 0x10: sw x6, 0(x8)
        c3.cpu.imem.mem[5] = 32'h00042483;  // 0x14: lw x9, 0(x8)
        c3.cpu.imem.mem[6] = 32'h0a500313;  // 0x18: addi x6, x0, 165
        c3.cpu.imem.mem[7] = 32'h0062a023;  // 0x1c: sw x6, 0(x5)
        c3.cpu.imem.mem[8] = 32'h0002a903;  // 0x20: lw x18, 0(x5)
        c3.cpu.imem.mem[9] = 32'h0042a983;  // 0x24: lw x19, 4(x5)
        c3.cpu.imem.mem[10] = 32'h00010337;  // 0x28: lui x6, 0x10
        c3.cpu.imem.mem[11] = 32'hfff30313;  // 0x2c: addi x6, x6, -1
        c3.cpu.imem.mem[12] = 32'h0062a223;  // 0x30: sw x6, 4(x5)
        c3.cpu.imem.mem[13] = 32'h0042aa03;  // 0x34: lw x20, 4(x5)
        c3.cpu.imem.mem[14] = 32'h0082aa83;  // 0x38: lw x21, 8(x5)
        c3.cpu.imem.mem[15] = 32'h00c2ab03;  // 0x3c: lw x22, 12(x5)
        c3.cpu.imem.mem[16] = 32'h0062a623;  // 0x40: sw x6, 12(x5)
        c3.cpu.imem.mem[17] = 32'h00c2ab83;  // 0x44: lw x23, 12(x5)
        c3.cpu.imem.mem[18] = 32'h07700313;  // 0x48: addi x6, x0, 119
        c3.cpu.imem.mem[19] = 32'h00628023;  // 0x4c: sb x6, 0(x5)
        c3.cpu.imem.mem[20] = 32'h00629023;  // 0x50: sh x6, 0(x5)
        c3.cpu.imem.mem[21] = 32'h00028c03;  // 0x54: lb x24, 0(x5)
        c3.cpu.imem.mem[22] = 32'h0002dc83;  // 0x58: lhu x25, 0(x5)
        c3.cpu.imem.mem[23] = 32'h0002ad03;  // 0x5c: lw x26, 0(x5)
        c3.cpu.imem.mem[24] = 32'hdeadc337;  // 0x60: lui x6, 0xdeadc
        c3.cpu.imem.mem[25] = 32'heef30313;  // 0x64: addi x6, x6, -273
        c3.cpu.imem.mem[26] = 32'h000013b7;  // 0x68: lui x7, 0x1
        c3.cpu.imem.mem[27] = 32'h60038393;  // 0x6c: addi x7, x7, 1536
        c3.cpu.imem.mem[28] = 32'h0063a023;  // 0x70: sw x6, 0(x7)
        c3.cpu.imem.mem[29] = 32'h0003ad83;  // 0x74: lw x27, 0(x7)
        c3.cpu.imem.mem[30] = 32'h01028e13;  // 0x78: addi x28, x5, 16
        c3.cpu.imem.mem[31] = 32'h006e2023;  // 0x7c: sw x6, 0(x28)
        c3.cpu.imem.mem[32] = 32'h000e2e83;  // 0x80: lw x29, 0(x28)
        c3.cpu.imem.mem[33] = 32'h60028e13;  // 0x84: addi x28, x5, 1536
        c3.cpu.imem.mem[34] = 32'h006e2023;  // 0x88: sw x6, 0(x28)
        c3.cpu.imem.mem[35] = 32'h000e2f03;  // 0x8c: lw x30, 0(x28)
        c3.cpu.imem.mem[36] = 32'h80000e37;  // 0x90: lui x28, 0x80000
        c3.cpu.imem.mem[37] = 32'h600e0e13;  // 0x94: addi x28, x28, 1536
        c3.cpu.imem.mem[38] = 32'h006e2023;  // 0x98: sw x6, 0(x28)
        c3.cpu.imem.mem[39] = 32'h000e2f83;  // 0x9c: lw x31, 0(x28)
        c3.cpu.imem.mem[40] = 32'h00042e03;  // 0xa0: lw x28, 0(x8)
        c3.cpu.imem.mem[41] = 32'h0000006f;  // 0xa4: jal x0, 0  # -> 0xa4
    end
    reg [31:0] script3 [0:1];
    initial begin
        script3[0] = 32'h00000011;
        script3[1] = 32'h00000022;
    end
    always @(swn3) sw3 = script3[(swn3 < 2) ? swn3 : 1];

    reg [31:0] shadow   [0:127];   // program k, register r -> index k*32 + r
    reg [31:0] expected [0:127];
    reg        lkind [0:255];   // 0 = LED write, 1 = CONSOLE write; index k*64 + n
    reg [31:0] lval  [0:255];
    reg        ekind [0:255];
    reg [31:0] eval  [0:255];
    integer i, cycles, errors = 0, prog_errors;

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

    // the pipeline's fetch address in the final 'j done' loop is done, done + 4 or done + 8
    task check_halt;
        input [31:0] got;
        input [31:0] halt;
    begin
        if (got !== halt && got !== halt + 32'd4 && got !== halt + 32'd8) begin
            prog_errors = prog_errors + 1;
            $display("  FAIL: fetch address in the halt loop got=%h expected %h, %h or %h",
                     got, halt, halt + 32'd4, halt + 32'd8);
        end
    end
    endtask

    initial begin
        for (i = 0; i < 128; i = i + 1) shadow[i] = 32'h0;
        expected[0] = 32'h00000000;
        expected[1] = 32'h00000000;
        expected[2] = 32'h00000000;
        expected[3] = 32'h00000000;
        expected[4] = 32'h00000000;
        expected[5] = 32'h10000000;
        expected[6] = 32'h00000100;
        expected[7] = 32'h00000100;
        expected[8] = 32'h00000000;
        expected[9] = 32'h000000ff;
        expected[10] = 32'h00000000;
        expected[11] = 32'h00000000;
        expected[12] = 32'h00000000;
        expected[13] = 32'h00000000;
        expected[14] = 32'h00000000;
        expected[15] = 32'h00000000;
        expected[16] = 32'h00000000;
        expected[17] = 32'h00000000;
        expected[18] = 32'h00000080;
        expected[19] = 32'h00000000;
        expected[20] = 32'h00000000;
        expected[21] = 32'h00000000;
        expected[22] = 32'h00000000;
        expected[23] = 32'h00000000;
        expected[24] = 32'h00000000;
        expected[25] = 32'h00000000;
        expected[26] = 32'h00000000;
        expected[27] = 32'h00000000;
        expected[28] = 32'h00000000;
        expected[29] = 32'h00000000;
        expected[30] = 32'h00000000;
        expected[31] = 32'h00000000;
        ekind[0] = 1'b0; eval[0] = 32'h00000001;
        ekind[1] = 1'b0; eval[1] = 32'h00000002;
        ekind[2] = 1'b0; eval[2] = 32'h00000004;
        ekind[3] = 1'b0; eval[3] = 32'h00000008;
        ekind[4] = 1'b0; eval[4] = 32'h00000010;
        ekind[5] = 1'b0; eval[5] = 32'h00000020;
        ekind[6] = 1'b0; eval[6] = 32'h00000040;
        ekind[7] = 1'b0; eval[7] = 32'h00000080;
        ekind[8] = 1'b0; eval[8] = 32'h00000000;
        expected[32] = 32'h00000000;
        expected[33] = 32'h00000000;
        expected[34] = 32'h00000000;
        expected[35] = 32'h00000000;
        expected[36] = 32'h00000000;
        expected[37] = 32'h10000000;
        expected[38] = 32'h00000000;
        expected[39] = 32'h00000010;
        expected[40] = 32'h00000000;
        expected[41] = 32'h000000b7;
        expected[42] = 32'h00000000;
        expected[43] = 32'h00000000;
        expected[44] = 32'h00000000;
        expected[45] = 32'h00000000;
        expected[46] = 32'h00000000;
        expected[47] = 32'h00000000;
        expected[48] = 32'h00000000;
        expected[49] = 32'h00000000;
        expected[50] = 32'h00000010;
        expected[51] = 32'h00000000;
        expected[52] = 32'h00000000;
        expected[53] = 32'h00000000;
        expected[54] = 32'h00000000;
        expected[55] = 32'h00000000;
        expected[56] = 32'h00000000;
        expected[57] = 32'h00000000;
        expected[58] = 32'h00000000;
        expected[59] = 32'h00000000;
        expected[60] = 32'h00000000;
        expected[61] = 32'h00000000;
        expected[62] = 32'h00000000;
        expected[63] = 32'h00000000;
        ekind[64] = 1'b0; eval[64] = 32'h00000004;
        ekind[65] = 1'b0; eval[65] = 32'h000000a6;
        ekind[66] = 1'b0; eval[66] = 32'h00000010;
        ekind[67] = 1'b0; eval[67] = 32'h00000000;
        expected[64] = 32'h00000000;
        expected[65] = 32'h00000000;
        expected[66] = 32'h00000000;
        expected[67] = 32'h00000000;
        expected[68] = 32'h00000000;
        expected[69] = 32'h10000000;
        expected[70] = 32'h0000000e;
        expected[71] = 32'h0000070e;
        expected[72] = 32'h00000700;
        expected[73] = 32'h0000000e;
        expected[74] = 32'h00000000;
        expected[75] = 32'h00000000;
        expected[76] = 32'h00000000;
        expected[77] = 32'h00000000;
        expected[78] = 32'h00000000;
        expected[79] = 32'h00000000;
        expected[80] = 32'h00000000;
        expected[81] = 32'h00000000;
        expected[82] = 32'h00000000;
        expected[83] = 32'h00000000;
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
        ekind[128] = 1'b1; eval[128] = 32'h00000048;
        ekind[129] = 1'b1; eval[129] = 32'h00000065;
        ekind[130] = 1'b1; eval[130] = 32'h0000006c;
        ekind[131] = 1'b1; eval[131] = 32'h0000006c;
        ekind[132] = 1'b1; eval[132] = 32'h0000006f;
        ekind[133] = 1'b1; eval[133] = 32'h0000002c;
        ekind[134] = 1'b1; eval[134] = 32'h00000020;
        ekind[135] = 1'b1; eval[135] = 32'h00000052;
        ekind[136] = 1'b1; eval[136] = 32'h00000056;
        ekind[137] = 1'b1; eval[137] = 32'h00000033;
        ekind[138] = 1'b1; eval[138] = 32'h00000032;
        ekind[139] = 1'b1; eval[139] = 32'h00000049;
        ekind[140] = 1'b1; eval[140] = 32'h00000021;
        ekind[141] = 1'b1; eval[141] = 32'h0000000a;
        expected[96] = 32'h00000000;
        expected[97] = 32'h00000000;
        expected[98] = 32'h00000000;
        expected[99] = 32'h00000000;
        expected[100] = 32'h00000000;
        expected[101] = 32'h10000000;
        expected[102] = 32'hdeadbeef;
        expected[103] = 32'h00001600;
        expected[104] = 32'h00000600;
        expected[105] = 32'h12345678;
        expected[106] = 32'h00000000;
        expected[107] = 32'h00000000;
        expected[108] = 32'h00000000;
        expected[109] = 32'h00000000;
        expected[110] = 32'h00000000;
        expected[111] = 32'h00000000;
        expected[112] = 32'h00000000;
        expected[113] = 32'h00000000;
        expected[114] = 32'h000000a5;
        expected[115] = 32'h00000011;
        expected[116] = 32'h00000022;
        expected[117] = 32'h00000000;
        expected[118] = 32'h00000000;
        expected[119] = 32'h00000000;
        expected[120] = 32'h00000000;
        expected[121] = 32'h00000000;
        expected[122] = 32'h000000a5;
        expected[123] = 32'h00000000;
        expected[124] = 32'h12345678;
        expected[125] = 32'h00000000;
        expected[126] = 32'h00000000;
        expected[127] = 32'h00000000;
        ekind[192] = 1'b0; eval[192] = 32'h000000a5;

        repeat (3) @(posedge clk);
        #1 rst = 0;

        for (cycles = 0; cycles < 400; cycles = cycles + 1) begin
            @(negedge clk);
            if (rw0 && rd0 != 5'd0) shadow[0+rd0] = wb0;
            if (lwe0) begin lkind[0+ln0] = 1'b0; lval[0+ln0] = c0.bus_wdata; ln0 = ln0 + 1; end
            if (cwe0) begin lkind[0+ln0] = 1'b1; lval[0+ln0] = {24'b0, cd0}; ln0 = ln0 + 1; end
            rs0 = c0.bus_read && (c0.bus_addr == SWITCH_ADDR) && (c0.bus_funct3 == 3'b010);
            if (rw1 && rd1 != 5'd0) shadow[32+rd1] = wb1;
            if (lwe1) begin lkind[64+ln1] = 1'b0; lval[64+ln1] = c1.bus_wdata; ln1 = ln1 + 1; end
            if (cwe1) begin lkind[64+ln1] = 1'b1; lval[64+ln1] = {24'b0, cd1}; ln1 = ln1 + 1; end
            rs1 = c1.bus_read && (c1.bus_addr == SWITCH_ADDR) && (c1.bus_funct3 == 3'b010);
            if (rw2 && rd2 != 5'd0) shadow[64+rd2] = wb2;
            if (lwe2) begin lkind[128+ln2] = 1'b0; lval[128+ln2] = c2.bus_wdata; ln2 = ln2 + 1; end
            if (cwe2) begin lkind[128+ln2] = 1'b1; lval[128+ln2] = {24'b0, cd2}; ln2 = ln2 + 1; end
            if (cwe2) $write("%c", cd2);
            rs2 = c2.bus_read && (c2.bus_addr == SWITCH_ADDR) && (c2.bus_funct3 == 3'b010);
            if (rw3 && rd3 != 5'd0) shadow[96+rd3] = wb3;
            if (lwe3) begin lkind[192+ln3] = 1'b0; lval[192+ln3] = c3.bus_wdata; ln3 = ln3 + 1; end
            if (cwe3) begin lkind[192+ln3] = 1'b1; lval[192+ln3] = {24'b0, cd3}; ln3 = ln3 + 1; end
            rs3 = c3.bus_read && (c3.bus_addr == SWITCH_ADDR) && (c3.bus_funct3 == 3'b010);
            @(posedge clk); #1;
            if (rs0) swn0 = swn0 + 1;     // the load has read this value; show the next one
            if (rs1) swn1 = swn1 + 1;     // the load has read this value; show the next one
            if (rs2) swn2 = swn2 + 1;     // the load has read this value; show the next one
            if (rs3) swn3 = swn3 + 1;     // the load has read this value; show the next one
        end
        #1;

        // ---- led_count
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[0+i], expected[0+i], "register");
        check_word({c0.ram.mem[32'h603], c0.ram.mem[32'h602], c0.ram.mem[32'h601], c0.ram.mem[32'h600]}, 32'h00000000, "ram[0x600]");
        check_word({c0.ram.mem[32'h703], c0.ram.mem[32'h702], c0.ram.mem[32'h701], c0.ram.mem[32'h700]}, 32'h00000000, "ram[0x700]");
        check_word({c0.cpu.dmem.mem[32'h603], c0.cpu.dmem.mem[32'h602], c0.cpu.dmem.mem[32'h601], c0.cpu.dmem.mem[32'h600]}, 32'h0, "internal DataMem unused");
        check_word({c0.cpu.dmem.mem[32'h703], c0.cpu.dmem.mem[32'h702], c0.cpu.dmem.mem[32'h701], c0.cpu.dmem.mem[32'h700]}, 32'h0, "internal DataMem unused");
        check_word(led0, 32'h00000000, "led_out");
        check_halt(pc0, 32'h00000028);
        check_word(swn0, 32'd0, "number of SWITCH reads");
        check_word(ln0, 32'd9, "number of LED/CONSOLE writes");
        for (i = 0; i < 9; i = i + 1) begin
            check_word({31'b0, lkind[0+i]}, {31'b0, ekind[0+i]}, "write kind (0 LED, 1 CONSOLE)");
            check_word(lval[0+i], eval[0+i], "written value");
        end
        if (prog_errors == 0) $display("PASS: led_count (39 instructions, 9 I/O writes)");
        else $display("FAIL: led_count (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;

        // ---- switch_echo
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[32+i], expected[32+i], "register");
        check_word({c1.ram.mem[32'h603], c1.ram.mem[32'h602], c1.ram.mem[32'h601], c1.ram.mem[32'h600]}, 32'h00000000, "ram[0x600]");
        check_word({c1.ram.mem[32'h703], c1.ram.mem[32'h702], c1.ram.mem[32'h701], c1.ram.mem[32'h700]}, 32'h00000000, "ram[0x700]");
        check_word({c1.cpu.dmem.mem[32'h603], c1.cpu.dmem.mem[32'h602], c1.cpu.dmem.mem[32'h601], c1.cpu.dmem.mem[32'h600]}, 32'h0, "internal DataMem unused");
        check_word({c1.cpu.dmem.mem[32'h703], c1.cpu.dmem.mem[32'h702], c1.cpu.dmem.mem[32'h701], c1.cpu.dmem.mem[32'h700]}, 32'h0, "internal DataMem unused");
        check_word(led1, 32'h00000000, "led_out");
        check_halt(pc1, 32'h00000028);
        check_word(swn1, 32'd4, "number of SWITCH reads");
        check_word(ln1, 32'd4, "number of LED/CONSOLE writes");
        for (i = 0; i < 4; i = i + 1) begin
            check_word({31'b0, lkind[64+i]}, {31'b0, ekind[64+i]}, "write kind (0 LED, 1 CONSOLE)");
            check_word(lval[64+i], eval[64+i], "written value");
        end
        if (prog_errors == 0) $display("PASS: switch_echo (25 instructions, 4 I/O writes)");
        else $display("FAIL: switch_echo (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;

        // ---- hello
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[64+i], expected[64+i], "register");
        check_word({c2.ram.mem[32'h603], c2.ram.mem[32'h602], c2.ram.mem[32'h601], c2.ram.mem[32'h600]}, 32'h00000000, "ram[0x600]");
        check_word({c2.ram.mem[32'h703], c2.ram.mem[32'h702], c2.ram.mem[32'h701], c2.ram.mem[32'h700]}, 32'h6c6c6548, "ram[0x700]");
        check_word({c2.ram.mem[32'h707], c2.ram.mem[32'h706], c2.ram.mem[32'h705], c2.ram.mem[32'h704]}, 32'h52202c6f, "ram[0x704]");
        check_word({c2.ram.mem[32'h70b], c2.ram.mem[32'h70a], c2.ram.mem[32'h709], c2.ram.mem[32'h708]}, 32'h49323356, "ram[0x708]");
        check_word({c2.ram.mem[32'h70f], c2.ram.mem[32'h70e], c2.ram.mem[32'h70d], c2.ram.mem[32'h70c]}, 32'h00000a21, "ram[0x70c]");
        check_word({c2.cpu.dmem.mem[32'h603], c2.cpu.dmem.mem[32'h602], c2.cpu.dmem.mem[32'h601], c2.cpu.dmem.mem[32'h600]}, 32'h0, "internal DataMem unused");
        check_word({c2.cpu.dmem.mem[32'h703], c2.cpu.dmem.mem[32'h702], c2.cpu.dmem.mem[32'h701], c2.cpu.dmem.mem[32'h700]}, 32'h0, "internal DataMem unused");
        check_word(led2, 32'h00000000, "led_out");
        check_halt(pc2, 32'h00000058);
        check_word(swn2, 32'd0, "number of SWITCH reads");
        check_word(ln2, 32'd14, "number of LED/CONSOLE writes");
        for (i = 0; i < 14; i = i + 1) begin
            check_word({31'b0, lkind[128+i]}, {31'b0, ekind[128+i]}, "write kind (0 LED, 1 CONSOLE)");
            check_word(lval[128+i], eval[128+i], "written value");
        end
        if (prog_errors == 0) $display("PASS: hello (104 instructions, 14 I/O writes)");
        else $display("FAIL: hello (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;

        // ---- map_probe
        prog_errors = 0;
        for (i = 0; i < 32; i = i + 1) check_word(shadow[96+i], expected[96+i], "register");
        check_word({c3.ram.mem[32'h603], c3.ram.mem[32'h602], c3.ram.mem[32'h601], c3.ram.mem[32'h600]}, 32'h12345678, "ram[0x600]");
        check_word({c3.ram.mem[32'h703], c3.ram.mem[32'h702], c3.ram.mem[32'h701], c3.ram.mem[32'h700]}, 32'h00000000, "ram[0x700]");
        check_word({c3.cpu.dmem.mem[32'h603], c3.cpu.dmem.mem[32'h602], c3.cpu.dmem.mem[32'h601], c3.cpu.dmem.mem[32'h600]}, 32'h0, "internal DataMem unused");
        check_word({c3.cpu.dmem.mem[32'h703], c3.cpu.dmem.mem[32'h702], c3.cpu.dmem.mem[32'h701], c3.cpu.dmem.mem[32'h700]}, 32'h0, "internal DataMem unused");
        check_word(led3, 32'h000000a5, "led_out");
        check_halt(pc3, 32'h000000a4);
        check_word(swn3, 32'd2, "number of SWITCH reads");
        check_word(ln3, 32'd1, "number of LED/CONSOLE writes");
        for (i = 0; i < 1; i = i + 1) begin
            check_word({31'b0, lkind[192+i]}, {31'b0, ekind[192+i]}, "write kind (0 LED, 1 CONSOLE)");
            check_word(lval[192+i], eval[192+i], "written value");
        end
        if (prog_errors == 0) $display("PASS: map_probe (42 instructions, 1 I/O writes)");
        else $display("FAIL: map_probe (%0d mismatches)", prog_errors);
        errors = errors + prog_errors;

        $display("");
        $display("========================================");
        $display("Pipelined Computer Test: %0d mismatch(es)", errors);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d mismatch(es)", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
