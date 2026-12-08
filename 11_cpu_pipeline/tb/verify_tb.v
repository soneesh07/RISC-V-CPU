`timescale 1ns/1ps
// Part 14, Step 5: verification and CPI comparison.
//
// Runs six programs (test_prog, fib, sum_array, mul, bubble_sort, byte_ops) one after the
// other on ONE pair of CPUs: the single-cycle CPU (Rv32iCpu) and the 5-stage pipeline
// (Rv32iPipelineCpu), side by side. Between programs: reset, instruction memory refilled
// with NOPs and loaded, data memory cleared. For every program it checks:
//   1. all 32 registers and all 4096 data-memory bytes: pipeline == single-cycle CPU
//   2. final registers and data memory == the expected values below, which were computed
//      with an external RISC-V reference simulator running the same programs and typed into
//      this testbench. (Registers a program never writes are 'x' in the register file, so the
//      pipeline's committed register writes are replayed into a shadow register file that
//      starts at 0.)
//   3. the sequence of committed register writes (rd, value) is identical to the
//      single-cycle CPU's: the wrong path never commits and nothing is lost
//   4. counts measured in the RTL equal the counts counted from the external reference's instruction trace:
//        instructions I (= single-cycle cycles), taken branches/jumps T (= flushes),
//        load-use stalls S
//   5. pipeline cycles == I + S + 2*T + 4   (4 = pipeline fill)
// Then it prints the CPI table.
// Cycle counting: cycle 0 is the first cycle after reset. The pipeline is finished when the
// final 'j done' has retired, which is 2 cycles after it is in EX. 'j done' counts as 1
// instruction; its own redirect is not counted (the program is finished when it retires).
// A flushed wrong-path instruction never reaches EX, so 'j done' in EX is always the real one,
// even in programs like fib whose backward branch fetches the halt address on the wrong path.
module Verify_tb;

    localparam NPROG = 6;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire [31:0] s_pc, s_instr, s_wb;
    wire        s_rw;
    wire [4:0]  s_rd;
    Rv32iCpu #(.PROGRAM("")) sc(
        .clk(clk), .rst(rst), .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb));

    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu #(.PROGRAM("")) pl(
        .clk(clk), .rst(rst), .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb));

    // ---------------- program list ----------------
    reg [8*12-1:0] pname [0:NPROG-1];
    initial begin
        pname[0] = "test_prog";
        pname[1] = "fib";
        pname[2] = "sum_array";
        pname[3] = "mul";
        pname[4] = "bubble_sort";
        pname[5] = "byte_ops";
    end

    // ---------------- expected values (from the external reference) for the current program ----------------
    reg [31:0] ref_regs [0:31];
    reg [31:0] ref_mem  [0:1023];         // data memory as words (only non-zero words are set)
    reg [31:0] ref_halt;                  // address of the final 'j done'
    integer    ref_i, ref_t, ref_s;       // instructions, taken branches/jumps, load-use stalls
    integer    q;

    task load_ref(input integer n);
        begin
            for (q = 0; q < 32; q = q + 1)   ref_regs[q] = 32'h0;
            for (q = 0; q < 1024; q = q + 1) ref_mem[q]  = 32'h0;
            case (n)
            0: begin   // test_prog
                ref_halt = 32'hd4; ref_i = 57; ref_t = 13; ref_s = 0;
                ref_regs[1] = 32'h0000000a;
                ref_regs[2] = 32'h00000014;
                ref_regs[3] = 32'h0000001e;
                ref_regs[4] = 32'h0000000a;
                ref_regs[6] = 32'h0000001e;
                ref_regs[7] = 32'h0000001e;
                ref_regs[8] = 32'h00000050;
                ref_regs[9] = 32'h00000014;
                ref_regs[10] = 32'hfffffff0;
                ref_regs[11] = 32'hfffffffc;
                ref_regs[12] = 32'h00000001;
                ref_regs[14] = 32'h12345000;
                ref_regs[15] = 32'h0000103c;
                ref_regs[16] = 32'h00000100;
                ref_regs[17] = 32'h0000001e;
                ref_regs[18] = 32'h12345000;
                ref_regs[20] = 32'h00000007;
                ref_regs[21] = 32'h00000008;
                ref_regs[22] = 32'h00000098;
                ref_regs[23] = 32'h00000005;
                ref_regs[24] = 32'h000000ac;
                ref_regs[25] = 32'h000000a8;
                ref_regs[26] = 32'h0000002a;
                ref_regs[27] = 32'h000000bd;
                ref_regs[28] = 32'h000000b8;
                ref_regs[29] = 32'h0000004d;
                ref_regs[31] = 32'h0000000f;
                ref_mem[64] = 32'h0000001e;   // byte address 0x100
                ref_mem[65] = 32'h12345000;   // byte address 0x104
            end
            1: begin   // fib
                ref_halt = 32'h34; ref_i = 84; ref_t = 10; ref_s = 0;
                ref_regs[5] = 32'h00000059;
                ref_regs[6] = 32'h00000090;
                ref_regs[7] = 32'h00000090;
                ref_regs[10] = 32'h00000037;
                ref_regs[28] = 32'h0000022c;
                ref_regs[29] = 32'h0000000b;
                ref_regs[30] = 32'h0000000b;
                ref_mem[129] = 32'h00000001;   // byte address 0x204
                ref_mem[130] = 32'h00000001;   // byte address 0x208
                ref_mem[131] = 32'h00000002;   // byte address 0x20c
                ref_mem[132] = 32'h00000003;   // byte address 0x210
                ref_mem[133] = 32'h00000005;   // byte address 0x214
                ref_mem[134] = 32'h00000008;   // byte address 0x218
                ref_mem[135] = 32'h0000000d;   // byte address 0x21c
                ref_mem[136] = 32'h00000015;   // byte address 0x220
                ref_mem[137] = 32'h00000022;   // byte address 0x224
                ref_mem[138] = 32'h00000037;   // byte address 0x228
            end
            2: begin   // sum_array
                ref_halt = 32'h74; ref_i = 81; ref_t = 12; ref_s = 8;
                ref_regs[5] = 32'h00000008;
                ref_regs[6] = 32'h0000031c;
                ref_regs[7] = 32'h00000006;
                ref_regs[10] = 32'h0000001d;
                ref_regs[11] = 32'h00000009;
                ref_regs[28] = 32'h00000300;
                ref_regs[29] = 32'h00000008;
                ref_mem[192] = 32'h00000003;   // byte address 0x300
                ref_mem[193] = 32'hffffffff;   // byte address 0x304
                ref_mem[194] = 32'h00000004;   // byte address 0x308
                ref_mem[195] = 32'h00000001;   // byte address 0x30c
                ref_mem[196] = 32'h00000005;   // byte address 0x310
                ref_mem[197] = 32'h00000009;   // byte address 0x314
                ref_mem[198] = 32'h00000002;   // byte address 0x318
                ref_mem[199] = 32'h00000006;   // byte address 0x31c
            end
            3: begin   // mul
                ref_halt = 32'h20; ref_i = 110; ref_t = 25; ref_s = 0;
                ref_regs[1] = 32'h0000001c;
                ref_regs[5] = 32'h000aad1e;
                ref_regs[6] = 32'h00000001;
                ref_regs[10] = 32'h000aad1e;
                ref_regs[18] = 32'h0000008f;
                ref_regs[19] = 32'h000aad1e;
            end
            4: begin   // bubble_sort
                ref_halt = 32'h78; ref_i = 252; ref_t = 42; ref_s = 28;
                ref_regs[5] = 32'h00000001;
                ref_regs[6] = 32'hfffffffd;
                ref_regs[7] = 32'hfffffffe;
                ref_regs[28] = 32'h00000400;
                ref_regs[29] = 32'h00000404;
                ref_mem[256] = 32'hfffffffd;   // byte address 0x400
                ref_mem[257] = 32'hfffffffe;   // byte address 0x404
                ref_mem[259] = 32'h00000001;   // byte address 0x40c
                ref_mem[260] = 32'h00000005;   // byte address 0x410
                ref_mem[261] = 32'h00000007;   // byte address 0x414
                ref_mem[262] = 32'h00000008;   // byte address 0x418
                ref_mem[263] = 32'h00000009;   // byte address 0x41c
            end
            5: begin   // byte_ops
                ref_halt = 32'h180; ref_i = 381; ref_t = 58; ref_s = 37;
                ref_regs[5] = 32'h0000000d;
                ref_regs[6] = 32'h0000000d;
                ref_regs[7] = 32'h0000070c;
                ref_regs[8] = 32'h00000600;
                ref_regs[9] = 32'h0000a501;
                ref_regs[10] = 32'h00000001;
                ref_regs[11] = 32'hffffffa5;
                ref_regs[12] = 32'hfffffff2;
                ref_regs[13] = 32'hffffff80;
                ref_regs[14] = 32'h000000a5;
                ref_regs[15] = 32'h00000080;
                ref_regs[16] = 32'hffffa501;
                ref_regs[17] = 32'hffff80f2;
                ref_regs[18] = 32'h000080f2;
                ref_regs[19] = 32'hbeef7fff;
                ref_regs[20] = 32'h00007fff;
                ref_regs[21] = 32'hffffbeef;
                ref_regs[22] = 32'hffffffbe;
                ref_regs[23] = 32'h80f2a501;
                ref_regs[24] = 32'ha5a5a5a5;
                ref_regs[25] = 32'h33324921;
                ref_regs[26] = 32'h00000052;
                ref_regs[27] = 32'h00000337;
                ref_regs[28] = 32'h00000048;
                ref_regs[29] = 32'h00000707;
                ref_regs[30] = 32'h00000006;
                ref_regs[31] = 32'h00000700;
                ref_mem[384] = 32'h80f2a501;   // byte address 0x600
                ref_mem[385] = 32'hbeef7fff;   // byte address 0x604
                ref_mem[386] = 32'ha5a5a5a5;   // byte address 0x608
                ref_mem[392] = 32'h11223344;   // byte address 0x620
                ref_mem[393] = 32'h1122ab44;   // byte address 0x624
                ref_mem[394] = 32'hbeefab44;   // byte address 0x628
                ref_mem[395] = 32'hbeefab34;   // byte address 0x62c
                ref_mem[448] = 32'h33324921;   // byte address 0x700
                ref_mem[449] = 32'h2c205256;   // byte address 0x704
                ref_mem[450] = 32'h454c4c4f;   // byte address 0x708
                ref_mem[451] = 32'h00000048;   // byte address 0x70c
            end
            endcase
        end
    endtask

    // ---------------- measurements (sampled at the falling edge) ----------------
    integer cycle = 0;
    integer sc_halt_cycle, ex_halt_cycle;
    integer redirects, stalls;
    integer s_n, p_n;
    reg        measuring = 0;
    reg [4:0]  s_log_rd [0:1023];
    reg [31:0] s_log_v  [0:1023];
    reg [4:0]  p_log_rd [0:1023];
    reg [31:0] p_log_v  [0:1023];
    reg [31:0] shadow [0:31];

    always @(negedge clk) if (measuring && !rst) begin
        if (sc_halt_cycle < 0 && s_pc == ref_halt) sc_halt_cycle = cycle;
        // the final 'j done' is in EX (jump bit set: a bubble has all controls 0)
        if (ex_halt_cycle < 0 && pl.id_ex_jump && pl.id_ex_pc == ref_halt) ex_halt_cycle = cycle;
        if (ex_halt_cycle < 0) begin
            if (pl.redirect) redirects = redirects + 1;
            if (pl.stall)    stalls    = stalls + 1;
        end
        if (s_rw && s_rd != 5'd0 && s_n < 1024) begin s_log_rd[s_n] = s_rd; s_log_v[s_n] = s_wb; s_n = s_n + 1; end
        if (p_rw && p_rd != 5'd0) begin
            if (p_n < 1024) begin p_log_rd[p_n] = p_rd; p_log_v[p_n] = p_wb; p_n = p_n + 1; end
            shadow[p_rd] = p_wb;
        end
        cycle = cycle + 1;
    end

    // ---------------- results per program ----------------
    integer res_instr [0:NPROG-1];
    integer res_s     [0:NPROG-1];
    integer res_t     [0:NPROG-1];
    integer res_sc    [0:NPROG-1];
    integer res_pl    [0:NPROG-1];
    integer res_err   [0:NPROG-1];
    integer errors, i, w, k;

    task fail(input [255:0] what, input integer idx, input [31:0] got, input [31:0] exp);
        begin
            errors = errors + 1;
            if (errors <= 10) $display("  FAIL %0s %0d: got %h expected %h", what, idx, got, exp);
        end
    endtask

    // ---------------- program words ----------------
    // Loads program n into the instruction memory of both CPUs. Called right after the memories
    // were refilled with NOPs, so everything beyond the program stays NOP.
    task load_program(input integer n);
        begin
            case (n)
                0: begin  // test_prog (54 words)
                    sc.imem.mem[0] = 32'h00500013; pl.imem.mem[0] = 32'h00500013;  // 0x00: addi x0, x0, 5
                    sc.imem.mem[1] = 32'h00a00093; pl.imem.mem[1] = 32'h00a00093;  // 0x04: addi x1, x0, 10
                    sc.imem.mem[2] = 32'h01400113; pl.imem.mem[2] = 32'h01400113;  // 0x08: addi x2, x0, 20
                    sc.imem.mem[3] = 32'h002081b3; pl.imem.mem[3] = 32'h002081b3;  // 0x0c: add x3, x1, x2
                    sc.imem.mem[4] = 32'h40110233; pl.imem.mem[4] = 32'h40110233;  // 0x10: sub x4, x2, x1
                    sc.imem.mem[5] = 32'h0020f2b3; pl.imem.mem[5] = 32'h0020f2b3;  // 0x14: and x5, x1, x2
                    sc.imem.mem[6] = 32'h0020e333; pl.imem.mem[6] = 32'h0020e333;  // 0x18: or x6, x1, x2
                    sc.imem.mem[7] = 32'h0020c3b3; pl.imem.mem[7] = 32'h0020c3b3;  // 0x1c: xor x7, x1, x2
                    sc.imem.mem[8] = 32'h00309413; pl.imem.mem[8] = 32'h00309413;  // 0x20: slli x8, x1, 3
                    sc.imem.mem[9] = 32'h00245493; pl.imem.mem[9] = 32'h00245493;  // 0x24: srli x9, x8, 2
                    sc.imem.mem[10] = 32'hff000513; pl.imem.mem[10] = 32'hff000513;  // 0x28: addi x10, x0, -16
                    sc.imem.mem[11] = 32'h40255593; pl.imem.mem[11] = 32'h40255593;  // 0x2c: srai x11, x10, 2
                    sc.imem.mem[12] = 32'h00152633; pl.imem.mem[12] = 32'h00152633;  // 0x30: slt x12, x10, x1
                    sc.imem.mem[13] = 32'h001536b3; pl.imem.mem[13] = 32'h001536b3;  // 0x34: sltu x13, x10, x1
                    sc.imem.mem[14] = 32'h12345737; pl.imem.mem[14] = 32'h12345737;  // 0x38: lui x14, 0x12345
                    sc.imem.mem[15] = 32'h00001797; pl.imem.mem[15] = 32'h00001797;  // 0x3c: auipc x15, 0x1
                    sc.imem.mem[16] = 32'h10000813; pl.imem.mem[16] = 32'h10000813;  // 0x40: addi x16, x0, 256
                    sc.imem.mem[17] = 32'h00382023; pl.imem.mem[17] = 32'h00382023;  // 0x44: sw x3, 0(x16)
                    sc.imem.mem[18] = 32'h00e82223; pl.imem.mem[18] = 32'h00e82223;  // 0x48: sw x14, 4(x16)
                    sc.imem.mem[19] = 32'h00082883; pl.imem.mem[19] = 32'h00082883;  // 0x4c: lw x17, 0(x16)
                    sc.imem.mem[20] = 32'h00482903; pl.imem.mem[20] = 32'h00482903;  // 0x50: lw x18, 4(x16)
                    sc.imem.mem[21] = 32'h00108463; pl.imem.mem[21] = 32'h00108463;  // 0x54: beq x1, x1, 8  # -> 0x5c
                    sc.imem.mem[22] = 32'h06300993; pl.imem.mem[22] = 32'h06300993;  // 0x58: addi x19, x0, 99
                    sc.imem.mem[23] = 32'h00209463; pl.imem.mem[23] = 32'h00209463;  // 0x5c: bne x1, x2, 8  # -> 0x64
                    sc.imem.mem[24] = 32'h06300993; pl.imem.mem[24] = 32'h06300993;  // 0x60: addi x19, x0, 99
                    sc.imem.mem[25] = 32'h00154463; pl.imem.mem[25] = 32'h00154463;  // 0x64: blt x10, x1, 8  # -> 0x6c
                    sc.imem.mem[26] = 32'h06300993; pl.imem.mem[26] = 32'h06300993;  // 0x68: addi x19, x0, 99
                    sc.imem.mem[27] = 32'h00a0d463; pl.imem.mem[27] = 32'h00a0d463;  // 0x6c: bge x1, x10, 8  # -> 0x74
                    sc.imem.mem[28] = 32'h06300993; pl.imem.mem[28] = 32'h06300993;  // 0x70: addi x19, x0, 99
                    sc.imem.mem[29] = 32'h00a0e463; pl.imem.mem[29] = 32'h00a0e463;  // 0x74: bltu x1, x10, 8  # -> 0x7c
                    sc.imem.mem[30] = 32'h06300993; pl.imem.mem[30] = 32'h06300993;  // 0x78: addi x19, x0, 99
                    sc.imem.mem[31] = 32'h00157463; pl.imem.mem[31] = 32'h00157463;  // 0x7c: bgeu x10, x1, 8  # -> 0x84
                    sc.imem.mem[32] = 32'h06300993; pl.imem.mem[32] = 32'h06300993;  // 0x80: addi x19, x0, 99
                    sc.imem.mem[33] = 32'h00208463; pl.imem.mem[33] = 32'h00208463;  // 0x84: beq x1, x2, 8  # -> 0x8c
                    sc.imem.mem[34] = 32'h00700a13; pl.imem.mem[34] = 32'h00700a13;  // 0x88: addi x20, x0, 7
                    sc.imem.mem[35] = 32'h00109463; pl.imem.mem[35] = 32'h00109463;  // 0x8c: bne x1, x1, 8  # -> 0x94
                    sc.imem.mem[36] = 32'h00800a93; pl.imem.mem[36] = 32'h00800a93;  // 0x90: addi x21, x0, 8
                    sc.imem.mem[37] = 32'h00800b6f; pl.imem.mem[37] = 32'h00800b6f;  // 0x94: jal x22, 8  # -> 0x9c
                    sc.imem.mem[38] = 32'h06300993; pl.imem.mem[38] = 32'h06300993;  // 0x98: addi x19, x0, 99
                    sc.imem.mem[39] = 32'h00500b93; pl.imem.mem[39] = 32'h00500b93;  // 0x9c: addi x23, x0, 5
                    sc.imem.mem[40] = 32'h0ac00c13; pl.imem.mem[40] = 32'h0ac00c13;  // 0xa0: addi x24, x0, 172
                    sc.imem.mem[41] = 32'h000c0ce7; pl.imem.mem[41] = 32'h000c0ce7;  // 0xa4: jalr x25, 0(x24)
                    sc.imem.mem[42] = 32'h06300993; pl.imem.mem[42] = 32'h06300993;  // 0xa8: addi x19, x0, 99
                    sc.imem.mem[43] = 32'h02a00d13; pl.imem.mem[43] = 32'h02a00d13;  // 0xac: addi x26, x0, 42
                    sc.imem.mem[44] = 32'h0bd00d93; pl.imem.mem[44] = 32'h0bd00d93;  // 0xb0: addi x27, x0, 189
                    sc.imem.mem[45] = 32'h000d8e67; pl.imem.mem[45] = 32'h000d8e67;  // 0xb4: jalr x28, 0(x27)
                    sc.imem.mem[46] = 32'h06300993; pl.imem.mem[46] = 32'h06300993;  // 0xb8: addi x19, x0, 99
                    sc.imem.mem[47] = 32'h04d00e93; pl.imem.mem[47] = 32'h04d00e93;  // 0xbc: addi x29, x0, 77
                    sc.imem.mem[48] = 32'h00500f13; pl.imem.mem[48] = 32'h00500f13;  // 0xc0: addi x30, x0, 5
                    sc.imem.mem[49] = 32'h00000f93; pl.imem.mem[49] = 32'h00000f93;  // 0xc4: addi x31, x0, 0
                    sc.imem.mem[50] = 32'h01ef8fb3; pl.imem.mem[50] = 32'h01ef8fb3;  // 0xc8: add x31, x31, x30
                    sc.imem.mem[51] = 32'hffff0f13; pl.imem.mem[51] = 32'hffff0f13;  // 0xcc: addi x30, x30, -1
                    sc.imem.mem[52] = 32'hfe0f1ce3; pl.imem.mem[52] = 32'hfe0f1ce3;  // 0xd0: bne x30, x0, -8  # -> 0xc8
                    sc.imem.mem[53] = 32'h0000006f; pl.imem.mem[53] = 32'h0000006f;  // 0xd4: jal x0, 0  # -> 0xd4
                end
                1: begin  // fib (14 words)
                    sc.imem.mem[0] = 32'h00000293; pl.imem.mem[0] = 32'h00000293;  // 0x00: addi x5, x0, 0
                    sc.imem.mem[1] = 32'h00100313; pl.imem.mem[1] = 32'h00100313;  // 0x04: addi x6, x0, 1
                    sc.imem.mem[2] = 32'h20000e13; pl.imem.mem[2] = 32'h20000e13;  // 0x08: addi x28, x0, 512
                    sc.imem.mem[3] = 32'h00000e93; pl.imem.mem[3] = 32'h00000e93;  // 0x0c: addi x29, x0, 0
                    sc.imem.mem[4] = 32'h00b00f13; pl.imem.mem[4] = 32'h00b00f13;  // 0x10: addi x30, x0, 11
                    sc.imem.mem[5] = 32'h005e2023; pl.imem.mem[5] = 32'h005e2023;  // 0x14: sw x5, 0(x28)
                    sc.imem.mem[6] = 32'h004e0e13; pl.imem.mem[6] = 32'h004e0e13;  // 0x18: addi x28, x28, 4
                    sc.imem.mem[7] = 32'h006283b3; pl.imem.mem[7] = 32'h006283b3;  // 0x1c: add x7, x5, x6
                    sc.imem.mem[8] = 32'h00030293; pl.imem.mem[8] = 32'h00030293;  // 0x20: addi x5, x6, 0
                    sc.imem.mem[9] = 32'h00038313; pl.imem.mem[9] = 32'h00038313;  // 0x24: addi x6, x7, 0
                    sc.imem.mem[10] = 32'h001e8e93; pl.imem.mem[10] = 32'h001e8e93;  // 0x28: addi x29, x29, 1
                    sc.imem.mem[11] = 32'hffeec4e3; pl.imem.mem[11] = 32'hffeec4e3;  // 0x2c: blt x29, x30, -24  # -> 0x14
                    sc.imem.mem[12] = 32'hffce2503; pl.imem.mem[12] = 32'hffce2503;  // 0x30: lw x10, -4(x28)
                    sc.imem.mem[13] = 32'h0000006f; pl.imem.mem[13] = 32'h0000006f;  // 0x34: jal x0, 0  # -> 0x34
                end
                2: begin  // sum_array (30 words)
                    sc.imem.mem[0] = 32'h30000e13; pl.imem.mem[0] = 32'h30000e13;  // 0x00: addi x28, x0, 768
                    sc.imem.mem[1] = 32'h00300293; pl.imem.mem[1] = 32'h00300293;  // 0x04: addi x5, x0, 3
                    sc.imem.mem[2] = 32'h005e2023; pl.imem.mem[2] = 32'h005e2023;  // 0x08: sw x5, 0(x28)
                    sc.imem.mem[3] = 32'hfff00293; pl.imem.mem[3] = 32'hfff00293;  // 0x0c: addi x5, x0, -1
                    sc.imem.mem[4] = 32'h005e2223; pl.imem.mem[4] = 32'h005e2223;  // 0x10: sw x5, 4(x28)
                    sc.imem.mem[5] = 32'h00400293; pl.imem.mem[5] = 32'h00400293;  // 0x14: addi x5, x0, 4
                    sc.imem.mem[6] = 32'h005e2423; pl.imem.mem[6] = 32'h005e2423;  // 0x18: sw x5, 8(x28)
                    sc.imem.mem[7] = 32'h00100293; pl.imem.mem[7] = 32'h00100293;  // 0x1c: addi x5, x0, 1
                    sc.imem.mem[8] = 32'h005e2623; pl.imem.mem[8] = 32'h005e2623;  // 0x20: sw x5, 12(x28)
                    sc.imem.mem[9] = 32'h00500293; pl.imem.mem[9] = 32'h00500293;  // 0x24: addi x5, x0, 5
                    sc.imem.mem[10] = 32'h005e2823; pl.imem.mem[10] = 32'h005e2823;  // 0x28: sw x5, 16(x28)
                    sc.imem.mem[11] = 32'h00900293; pl.imem.mem[11] = 32'h00900293;  // 0x2c: addi x5, x0, 9
                    sc.imem.mem[12] = 32'h005e2a23; pl.imem.mem[12] = 32'h005e2a23;  // 0x30: sw x5, 20(x28)
                    sc.imem.mem[13] = 32'h00200293; pl.imem.mem[13] = 32'h00200293;  // 0x34: addi x5, x0, 2
                    sc.imem.mem[14] = 32'h005e2c23; pl.imem.mem[14] = 32'h005e2c23;  // 0x38: sw x5, 24(x28)
                    sc.imem.mem[15] = 32'h00600293; pl.imem.mem[15] = 32'h00600293;  // 0x3c: addi x5, x0, 6
                    sc.imem.mem[16] = 32'h005e2e23; pl.imem.mem[16] = 32'h005e2e23;  // 0x40: sw x5, 28(x28)
                    sc.imem.mem[17] = 32'h00800e93; pl.imem.mem[17] = 32'h00800e93;  // 0x44: addi x29, x0, 8
                    sc.imem.mem[18] = 32'h00000293; pl.imem.mem[18] = 32'h00000293;  // 0x48: addi x5, x0, 0
                    sc.imem.mem[19] = 32'h00000513; pl.imem.mem[19] = 32'h00000513;  // 0x4c: addi x10, x0, 0
                    sc.imem.mem[20] = 32'h000e2583; pl.imem.mem[20] = 32'h000e2583;  // 0x50: lw x11, 0(x28)
                    sc.imem.mem[21] = 32'h00229313; pl.imem.mem[21] = 32'h00229313;  // 0x54: slli x6, x5, 2
                    sc.imem.mem[22] = 32'h01c30333; pl.imem.mem[22] = 32'h01c30333;  // 0x58: add x6, x6, x28
                    sc.imem.mem[23] = 32'h00032383; pl.imem.mem[23] = 32'h00032383;  // 0x5c: lw x7, 0(x6)
                    sc.imem.mem[24] = 32'h00750533; pl.imem.mem[24] = 32'h00750533;  // 0x60: add x10, x10, x7
                    sc.imem.mem[25] = 32'h0075d463; pl.imem.mem[25] = 32'h0075d463;  // 0x64: bge x11, x7, 8  # -> 0x6c
                    sc.imem.mem[26] = 32'h00038593; pl.imem.mem[26] = 32'h00038593;  // 0x68: addi x11, x7, 0
                    sc.imem.mem[27] = 32'h00128293; pl.imem.mem[27] = 32'h00128293;  // 0x6c: addi x5, x5, 1
                    sc.imem.mem[28] = 32'hffd2c2e3; pl.imem.mem[28] = 32'hffd2c2e3;  // 0x70: blt x5, x29, -28  # -> 0x54
                    sc.imem.mem[29] = 32'h0000006f; pl.imem.mem[29] = 32'h0000006f;  // 0x74: jal x0, 0  # -> 0x74
                end
                3: begin  // mul (19 words)
                    sc.imem.mem[0] = 32'h00d00513; pl.imem.mem[0] = 32'h00d00513;  // 0x00: addi x10, x0, 13
                    sc.imem.mem[1] = 32'h00b00593; pl.imem.mem[1] = 32'h00b00593;  // 0x04: addi x11, x0, 11
                    sc.imem.mem[2] = 32'h01c000ef; pl.imem.mem[2] = 32'h01c000ef;  // 0x08: jal x1, 28  # -> 0x24
                    sc.imem.mem[3] = 32'h00050913; pl.imem.mem[3] = 32'h00050913;  // 0x0c: addi x18, x10, 0
                    sc.imem.mem[4] = 32'h4d200513; pl.imem.mem[4] = 32'h4d200513;  // 0x10: addi x10, x0, 1234
                    sc.imem.mem[5] = 32'h23700593; pl.imem.mem[5] = 32'h23700593;  // 0x14: addi x11, x0, 567
                    sc.imem.mem[6] = 32'h00c000ef; pl.imem.mem[6] = 32'h00c000ef;  // 0x18: jal x1, 12  # -> 0x24
                    sc.imem.mem[7] = 32'h00050993; pl.imem.mem[7] = 32'h00050993;  // 0x1c: addi x19, x10, 0
                    sc.imem.mem[8] = 32'h0000006f; pl.imem.mem[8] = 32'h0000006f;  // 0x20: jal x0, 0  # -> 0x20
                    sc.imem.mem[9] = 32'h00000293; pl.imem.mem[9] = 32'h00000293;  // 0x24: addi x5, x0, 0
                    sc.imem.mem[10] = 32'h00058e63; pl.imem.mem[10] = 32'h00058e63;  // 0x28: beq x11, x0, 28  # -> 0x44
                    sc.imem.mem[11] = 32'h0015f313; pl.imem.mem[11] = 32'h0015f313;  // 0x2c: andi x6, x11, 1
                    sc.imem.mem[12] = 32'h00030463; pl.imem.mem[12] = 32'h00030463;  // 0x30: beq x6, x0, 8  # -> 0x38
                    sc.imem.mem[13] = 32'h00a282b3; pl.imem.mem[13] = 32'h00a282b3;  // 0x34: add x5, x5, x10
                    sc.imem.mem[14] = 32'h00151513; pl.imem.mem[14] = 32'h00151513;  // 0x38: slli x10, x10, 1
                    sc.imem.mem[15] = 32'h0015d593; pl.imem.mem[15] = 32'h0015d593;  // 0x3c: srli x11, x11, 1
                    sc.imem.mem[16] = 32'hfe9ff06f; pl.imem.mem[16] = 32'hfe9ff06f;  // 0x40: jal x0, -24  # -> 0x28
                    sc.imem.mem[17] = 32'h00028513; pl.imem.mem[17] = 32'h00028513;  // 0x44: addi x10, x5, 0
                    sc.imem.mem[18] = 32'h00008067; pl.imem.mem[18] = 32'h00008067;  // 0x48: jalr x0, 0(x1)
                end
                4: begin  // bubble_sort (31 words)
                    sc.imem.mem[0] = 32'h40000e13; pl.imem.mem[0] = 32'h40000e13;  // 0x00: addi x28, x0, 1024
                    sc.imem.mem[1] = 32'h00500293; pl.imem.mem[1] = 32'h00500293;  // 0x04: addi x5, x0, 5
                    sc.imem.mem[2] = 32'h005e2023; pl.imem.mem[2] = 32'h005e2023;  // 0x08: sw x5, 0(x28)
                    sc.imem.mem[3] = 32'hffe00293; pl.imem.mem[3] = 32'hffe00293;  // 0x0c: addi x5, x0, -2
                    sc.imem.mem[4] = 32'h005e2223; pl.imem.mem[4] = 32'h005e2223;  // 0x10: sw x5, 4(x28)
                    sc.imem.mem[5] = 32'h00900293; pl.imem.mem[5] = 32'h00900293;  // 0x14: addi x5, x0, 9
                    sc.imem.mem[6] = 32'h005e2423; pl.imem.mem[6] = 32'h005e2423;  // 0x18: sw x5, 8(x28)
                    sc.imem.mem[7] = 32'h00100293; pl.imem.mem[7] = 32'h00100293;  // 0x1c: addi x5, x0, 1
                    sc.imem.mem[8] = 32'h005e2623; pl.imem.mem[8] = 32'h005e2623;  // 0x20: sw x5, 12(x28)
                    sc.imem.mem[9] = 32'h00700293; pl.imem.mem[9] = 32'h00700293;  // 0x24: addi x5, x0, 7
                    sc.imem.mem[10] = 32'h005e2823; pl.imem.mem[10] = 32'h005e2823;  // 0x28: sw x5, 16(x28)
                    sc.imem.mem[11] = 32'hffd00293; pl.imem.mem[11] = 32'hffd00293;  // 0x2c: addi x5, x0, -3
                    sc.imem.mem[12] = 32'h005e2a23; pl.imem.mem[12] = 32'h005e2a23;  // 0x30: sw x5, 20(x28)
                    sc.imem.mem[13] = 32'h00800293; pl.imem.mem[13] = 32'h00800293;  // 0x34: addi x5, x0, 8
                    sc.imem.mem[14] = 32'h005e2c23; pl.imem.mem[14] = 32'h005e2c23;  // 0x38: sw x5, 24(x28)
                    sc.imem.mem[15] = 32'h000e2e23; pl.imem.mem[15] = 32'h000e2e23;  // 0x3c: sw x0, 28(x28)
                    sc.imem.mem[16] = 32'h00700413; pl.imem.mem[16] = 32'h00700413;  // 0x40: addi x8, x0, 7
                    sc.imem.mem[17] = 32'h02040a63; pl.imem.mem[17] = 32'h02040a63;  // 0x44: beq x8, x0, 52  # -> 0x78
                    sc.imem.mem[18] = 32'h00000293; pl.imem.mem[18] = 32'h00000293;  // 0x48: addi x5, x0, 0
                    sc.imem.mem[19] = 32'h000e0e93; pl.imem.mem[19] = 32'h000e0e93;  // 0x4c: addi x29, x28, 0
                    sc.imem.mem[20] = 32'h000ea303; pl.imem.mem[20] = 32'h000ea303;  // 0x50: lw x6, 0(x29)
                    sc.imem.mem[21] = 32'h004ea383; pl.imem.mem[21] = 32'h004ea383;  // 0x54: lw x7, 4(x29)
                    sc.imem.mem[22] = 32'h0063d663; pl.imem.mem[22] = 32'h0063d663;  // 0x58: bge x7, x6, 12  # -> 0x64
                    sc.imem.mem[23] = 32'h007ea023; pl.imem.mem[23] = 32'h007ea023;  // 0x5c: sw x7, 0(x29)
                    sc.imem.mem[24] = 32'h006ea223; pl.imem.mem[24] = 32'h006ea223;  // 0x60: sw x6, 4(x29)
                    sc.imem.mem[25] = 32'h004e8e93; pl.imem.mem[25] = 32'h004e8e93;  // 0x64: addi x29, x29, 4
                    sc.imem.mem[26] = 32'h00128293; pl.imem.mem[26] = 32'h00128293;  // 0x68: addi x5, x5, 1
                    sc.imem.mem[27] = 32'hfe82c2e3; pl.imem.mem[27] = 32'hfe82c2e3;  // 0x6c: blt x5, x8, -28  # -> 0x50
                    sc.imem.mem[28] = 32'hfff40413; pl.imem.mem[28] = 32'hfff40413;  // 0x70: addi x8, x8, -1
                    sc.imem.mem[29] = 32'hfd1ff06f; pl.imem.mem[29] = 32'hfd1ff06f;  // 0x74: jal x0, -48  # -> 0x44
                    sc.imem.mem[30] = 32'h0000006f; pl.imem.mem[30] = 32'h0000006f;  // 0x78: jal x0, 0  # -> 0x78
                end
                5: begin  // byte_ops (97 words)
                    sc.imem.mem[0] = 32'h60000413; pl.imem.mem[0] = 32'h60000413;  // 0x00: addi x8, x0, 1536
                    sc.imem.mem[1] = 32'h80f2a2b7; pl.imem.mem[1] = 32'h80f2a2b7;  // 0x04: lui x5, 0x80f2a
                    sc.imem.mem[2] = 32'h50128293; pl.imem.mem[2] = 32'h50128293;  // 0x08: addi x5, x5, 1281
                    sc.imem.mem[3] = 32'h00542023; pl.imem.mem[3] = 32'h00542023;  // 0x0c: sw x5, 0(x8)
                    sc.imem.mem[4] = 32'h00040503; pl.imem.mem[4] = 32'h00040503;  // 0x10: lb x10, 0(x8)
                    sc.imem.mem[5] = 32'h00140583; pl.imem.mem[5] = 32'h00140583;  // 0x14: lb x11, 1(x8)
                    sc.imem.mem[6] = 32'h00240603; pl.imem.mem[6] = 32'h00240603;  // 0x18: lb x12, 2(x8)
                    sc.imem.mem[7] = 32'h00340683; pl.imem.mem[7] = 32'h00340683;  // 0x1c: lb x13, 3(x8)
                    sc.imem.mem[8] = 32'h00144703; pl.imem.mem[8] = 32'h00144703;  // 0x20: lbu x14, 1(x8)
                    sc.imem.mem[9] = 32'h00344783; pl.imem.mem[9] = 32'h00344783;  // 0x24: lbu x15, 3(x8)
                    sc.imem.mem[10] = 32'h00041803; pl.imem.mem[10] = 32'h00041803;  // 0x28: lh x16, 0(x8)
                    sc.imem.mem[11] = 32'h00241883; pl.imem.mem[11] = 32'h00241883;  // 0x2c: lh x17, 2(x8)
                    sc.imem.mem[12] = 32'h00045483; pl.imem.mem[12] = 32'h00045483;  // 0x30: lhu x9, 0(x8)
                    sc.imem.mem[13] = 32'h00245903; pl.imem.mem[13] = 32'h00245903;  // 0x34: lhu x18, 2(x8)
                    sc.imem.mem[14] = 32'ha5a5a2b7; pl.imem.mem[14] = 32'ha5a5a2b7;  // 0x38: lui x5, 0xa5a5a
                    sc.imem.mem[15] = 32'h5a528293; pl.imem.mem[15] = 32'h5a528293;  // 0x3c: addi x5, x5, 1445
                    sc.imem.mem[16] = 32'h00542423; pl.imem.mem[16] = 32'h00542423;  // 0x40: sw x5, 8(x8)
                    sc.imem.mem[17] = 32'h112232b7; pl.imem.mem[17] = 32'h112232b7;  // 0x44: lui x5, 0x11223
                    sc.imem.mem[18] = 32'h34428293; pl.imem.mem[18] = 32'h34428293;  // 0x48: addi x5, x5, 836
                    sc.imem.mem[19] = 32'h00542223; pl.imem.mem[19] = 32'h00542223;  // 0x4c: sw x5, 4(x8)
                    sc.imem.mem[20] = 32'h00442383; pl.imem.mem[20] = 32'h00442383;  // 0x50: lw x7, 4(x8)
                    sc.imem.mem[21] = 32'h02742023; pl.imem.mem[21] = 32'h02742023;  // 0x54: sw x7, 32(x8)
                    sc.imem.mem[22] = 32'h0ab00313; pl.imem.mem[22] = 32'h0ab00313;  // 0x58: addi x6, x0, 171
                    sc.imem.mem[23] = 32'h006402a3; pl.imem.mem[23] = 32'h006402a3;  // 0x5c: sb x6, 5(x8)
                    sc.imem.mem[24] = 32'h00442383; pl.imem.mem[24] = 32'h00442383;  // 0x60: lw x7, 4(x8)
                    sc.imem.mem[25] = 32'h02742223; pl.imem.mem[25] = 32'h02742223;  // 0x64: sw x7, 36(x8)
                    sc.imem.mem[26] = 32'h0000c337; pl.imem.mem[26] = 32'h0000c337;  // 0x68: lui x6, 0xc
                    sc.imem.mem[27] = 32'heef30313; pl.imem.mem[27] = 32'heef30313;  // 0x6c: addi x6, x6, -273
                    sc.imem.mem[28] = 32'h00641323; pl.imem.mem[28] = 32'h00641323;  // 0x70: sh x6, 6(x8)
                    sc.imem.mem[29] = 32'h00442383; pl.imem.mem[29] = 32'h00442383;  // 0x74: lw x7, 4(x8)
                    sc.imem.mem[30] = 32'h02742423; pl.imem.mem[30] = 32'h02742423;  // 0x78: sw x7, 40(x8)
                    sc.imem.mem[31] = 32'h00001337; pl.imem.mem[31] = 32'h00001337;  // 0x7c: lui x6, 0x1
                    sc.imem.mem[32] = 32'h23430313; pl.imem.mem[32] = 32'h23430313;  // 0x80: addi x6, x6, 564
                    sc.imem.mem[33] = 32'h00640223; pl.imem.mem[33] = 32'h00640223;  // 0x84: sb x6, 4(x8)
                    sc.imem.mem[34] = 32'h00442383; pl.imem.mem[34] = 32'h00442383;  // 0x88: lw x7, 4(x8)
                    sc.imem.mem[35] = 32'h02742623; pl.imem.mem[35] = 32'h02742623;  // 0x8c: sw x7, 44(x8)
                    sc.imem.mem[36] = 32'h00008337; pl.imem.mem[36] = 32'h00008337;  // 0x90: lui x6, 0x8
                    sc.imem.mem[37] = 32'hfff30313; pl.imem.mem[37] = 32'hfff30313;  // 0x94: addi x6, x6, -1
                    sc.imem.mem[38] = 32'h00641223; pl.imem.mem[38] = 32'h00641223;  // 0x98: sh x6, 4(x8)
                    sc.imem.mem[39] = 32'h00442983; pl.imem.mem[39] = 32'h00442983;  // 0x9c: lw x19, 4(x8)
                    sc.imem.mem[40] = 32'h00441a03; pl.imem.mem[40] = 32'h00441a03;  // 0xa0: lh x20, 4(x8)
                    sc.imem.mem[41] = 32'h00641a83; pl.imem.mem[41] = 32'h00641a83;  // 0xa4: lh x21, 6(x8)
                    sc.imem.mem[42] = 32'h00740b03; pl.imem.mem[42] = 32'h00740b03;  // 0xa8: lb x22, 7(x8)
                    sc.imem.mem[43] = 32'h00042b83; pl.imem.mem[43] = 32'h00042b83;  // 0xac: lw x23, 0(x8)
                    sc.imem.mem[44] = 32'h00842c03; pl.imem.mem[44] = 32'h00842c03;  // 0xb0: lw x24, 8(x8)
                    sc.imem.mem[45] = 32'h70000f93; pl.imem.mem[45] = 32'h70000f93;  // 0xb4: addi x31, x0, 1792
                    sc.imem.mem[46] = 32'h6c6c62b7; pl.imem.mem[46] = 32'h6c6c62b7;  // 0xb8: lui x5, 0x6c6c6
                    sc.imem.mem[47] = 32'h54828293; pl.imem.mem[47] = 32'h54828293;  // 0xbc: addi x5, x5, 1352
                    sc.imem.mem[48] = 32'h005fa023; pl.imem.mem[48] = 32'h005fa023;  // 0xc0: sw x5, 0(x31)
                    sc.imem.mem[49] = 32'h522032b7; pl.imem.mem[49] = 32'h522032b7;  // 0xc4: lui x5, 0x52203
                    sc.imem.mem[50] = 32'hc6f28293; pl.imem.mem[50] = 32'hc6f28293;  // 0xc8: addi x5, x5, -913
                    sc.imem.mem[51] = 32'h005fa223; pl.imem.mem[51] = 32'h005fa223;  // 0xcc: sw x5, 4(x31)
                    sc.imem.mem[52] = 32'h493232b7; pl.imem.mem[52] = 32'h493232b7;  // 0xd0: lui x5, 0x49323
                    sc.imem.mem[53] = 32'h35628293; pl.imem.mem[53] = 32'h35628293;  // 0xd4: addi x5, x5, 854
                    sc.imem.mem[54] = 32'h005fa423; pl.imem.mem[54] = 32'h005fa423;  // 0xd8: sw x5, 8(x31)
                    sc.imem.mem[55] = 32'h02100293; pl.imem.mem[55] = 32'h02100293;  // 0xdc: addi x5, x0, 33
                    sc.imem.mem[56] = 32'h005fa623; pl.imem.mem[56] = 32'h005fa623;  // 0xe0: sw x5, 12(x31)
                    sc.imem.mem[57] = 32'h00000313; pl.imem.mem[57] = 32'h00000313;  // 0xe4: addi x6, x0, 0
                    sc.imem.mem[58] = 32'h006f83b3; pl.imem.mem[58] = 32'h006f83b3;  // 0xe8: add x7, x31, x6
                    sc.imem.mem[59] = 32'h0003ce03; pl.imem.mem[59] = 32'h0003ce03;  // 0xec: lbu x28, 0(x7)
                    sc.imem.mem[60] = 32'h000e0663; pl.imem.mem[60] = 32'h000e0663;  // 0xf0: beq x28, x0, 12  # -> 0xfc
                    sc.imem.mem[61] = 32'h00130313; pl.imem.mem[61] = 32'h00130313;  // 0xf4: addi x6, x6, 1
                    sc.imem.mem[62] = 32'hff1ff06f; pl.imem.mem[62] = 32'hff1ff06f;  // 0xf8: jal x0, -16  # -> 0xe8
                    sc.imem.mem[63] = 32'h00000293; pl.imem.mem[63] = 32'h00000293;  // 0xfc: addi x5, x0, 0
                    sc.imem.mem[64] = 32'h0262d663; pl.imem.mem[64] = 32'h0262d663;  // 0x100: bge x5, x6, 44  # -> 0x12c
                    sc.imem.mem[65] = 32'h005f83b3; pl.imem.mem[65] = 32'h005f83b3;  // 0x104: add x7, x31, x5
                    sc.imem.mem[66] = 32'h0003ce03; pl.imem.mem[66] = 32'h0003ce03;  // 0x108: lbu x28, 0(x7)
                    sc.imem.mem[67] = 32'h06100e93; pl.imem.mem[67] = 32'h06100e93;  // 0x10c: addi x29, x0, 97
                    sc.imem.mem[68] = 32'h01de4a63; pl.imem.mem[68] = 32'h01de4a63;  // 0x110: blt x28, x29, 20  # -> 0x124
                    sc.imem.mem[69] = 32'h07a00e93; pl.imem.mem[69] = 32'h07a00e93;  // 0x114: addi x29, x0, 122
                    sc.imem.mem[70] = 32'h01cec663; pl.imem.mem[70] = 32'h01cec663;  // 0x118: blt x29, x28, 12  # -> 0x124
                    sc.imem.mem[71] = 32'hfe0e0e13; pl.imem.mem[71] = 32'hfe0e0e13;  // 0x11c: addi x28, x28, -32
                    sc.imem.mem[72] = 32'h01c38023; pl.imem.mem[72] = 32'h01c38023;  // 0x120: sb x28, 0(x7)
                    sc.imem.mem[73] = 32'h00128293; pl.imem.mem[73] = 32'h00128293;  // 0x124: addi x5, x5, 1
                    sc.imem.mem[74] = 32'hfd9ff06f; pl.imem.mem[74] = 32'hfd9ff06f;  // 0x128: jal x0, -40  # -> 0x100
                    sc.imem.mem[75] = 32'h00000293; pl.imem.mem[75] = 32'h00000293;  // 0x12c: addi x5, x0, 0
                    sc.imem.mem[76] = 32'hfff30f13; pl.imem.mem[76] = 32'hfff30f13;  // 0x130: addi x30, x6, -1
                    sc.imem.mem[77] = 32'h03e2d463; pl.imem.mem[77] = 32'h03e2d463;  // 0x134: bge x5, x30, 40  # -> 0x15c
                    sc.imem.mem[78] = 32'h005f83b3; pl.imem.mem[78] = 32'h005f83b3;  // 0x138: add x7, x31, x5
                    sc.imem.mem[79] = 32'h01ef8eb3; pl.imem.mem[79] = 32'h01ef8eb3;  // 0x13c: add x29, x31, x30
                    sc.imem.mem[80] = 32'h0003ce03; pl.imem.mem[80] = 32'h0003ce03;  // 0x140: lbu x28, 0(x7)
                    sc.imem.mem[81] = 32'h000ecd03; pl.imem.mem[81] = 32'h000ecd03;  // 0x144: lbu x26, 0(x29)
                    sc.imem.mem[82] = 32'h01a38023; pl.imem.mem[82] = 32'h01a38023;  // 0x148: sb x26, 0(x7)
                    sc.imem.mem[83] = 32'h01ce8023; pl.imem.mem[83] = 32'h01ce8023;  // 0x14c: sb x28, 0(x29)
                    sc.imem.mem[84] = 32'h00128293; pl.imem.mem[84] = 32'h00128293;  // 0x150: addi x5, x5, 1
                    sc.imem.mem[85] = 32'hffff0f13; pl.imem.mem[85] = 32'hffff0f13;  // 0x154: addi x30, x30, -1
                    sc.imem.mem[86] = 32'hfddff06f; pl.imem.mem[86] = 32'hfddff06f;  // 0x158: jal x0, -36  # -> 0x134
                    sc.imem.mem[87] = 32'h00000293; pl.imem.mem[87] = 32'h00000293;  // 0x15c: addi x5, x0, 0
                    sc.imem.mem[88] = 32'h00000d93; pl.imem.mem[88] = 32'h00000d93;  // 0x160: addi x27, x0, 0
                    sc.imem.mem[89] = 32'h0062dc63; pl.imem.mem[89] = 32'h0062dc63;  // 0x164: bge x5, x6, 24  # -> 0x17c
                    sc.imem.mem[90] = 32'h005f83b3; pl.imem.mem[90] = 32'h005f83b3;  // 0x168: add x7, x31, x5
                    sc.imem.mem[91] = 32'h0003ce03; pl.imem.mem[91] = 32'h0003ce03;  // 0x16c: lbu x28, 0(x7)
                    sc.imem.mem[92] = 32'h01cd8db3; pl.imem.mem[92] = 32'h01cd8db3;  // 0x170: add x27, x27, x28
                    sc.imem.mem[93] = 32'h00128293; pl.imem.mem[93] = 32'h00128293;  // 0x174: addi x5, x5, 1
                    sc.imem.mem[94] = 32'hfedff06f; pl.imem.mem[94] = 32'hfedff06f;  // 0x178: jal x0, -20  # -> 0x164
                    sc.imem.mem[95] = 32'h000fac83; pl.imem.mem[95] = 32'h000fac83;  // 0x17c: lw x25, 0(x31)
                    sc.imem.mem[96] = 32'h0000006f; pl.imem.mem[96] = 32'h0000006f;  // 0x180: jal x0, 0  # -> 0x180
                end
                default: ;
            endcase
        end
    endtask

    task run_program(input integer n);
        integer instr, T, S, sc_cycles, pl_cycles, exp_cycles;
        begin
            errors = 0;
            // reset and load
            rst = 1;
            measuring = 0;
            for (i = 0; i < 1024; i = i + 1) begin
                sc.imem.mem[i] = 32'h00000013;
                pl.imem.mem[i] = 32'h00000013;
            end
            load_program(n);
            for (i = 0; i < 4096; i = i + 1) begin
                sc.dmem.mem[i] = 8'h00;
                pl.dmem.mem[i] = 8'h00;
            end
            load_ref(n);
            for (i = 0; i < 32; i = i + 1) shadow[i] = 32'h0;
            cycle = 0; sc_halt_cycle = -1; ex_halt_cycle = -1;
            redirects = 0; stalls = 0; s_n = 0; p_n = 0;
            repeat (3) @(posedge clk);
            #1 rst = 0; measuring = 1;
            repeat (1500) @(posedge clk);       // the longest program needs about 540 cycles
            #1 measuring = 0;

            // 1. pipeline == single-cycle CPU
            for (i = 0; i < 32; i = i + 1)
                if (pl.rf.reg_out[i] !== sc.rf.reg_out[i]) fail("reg pipeline vs single-cycle, x", i, pl.rf.reg_out[i], sc.rf.reg_out[i]);
            for (i = 0; i < 4096; i = i + 1)
                if (pl.dmem.mem[i] !== sc.dmem.mem[i]) fail("mem byte pipeline vs single-cycle", i, pl.dmem.mem[i], sc.dmem.mem[i]);
            // 2. == external reference
            for (i = 0; i < 32; i = i + 1)
                if (shadow[i] !== ref_regs[i]) fail("reg vs reference, x", i, shadow[i], ref_regs[i]);
            for (w = 0; w < 1024; w = w + 1)
                if ({pl.dmem.mem[4*w+3], pl.dmem.mem[4*w+2], pl.dmem.mem[4*w+1], pl.dmem.mem[4*w]} !== ref_mem[w])
                    fail("mem word vs reference", w, {pl.dmem.mem[4*w+3], pl.dmem.mem[4*w+2], pl.dmem.mem[4*w+1], pl.dmem.mem[4*w]}, ref_mem[w]);
            // 3. committed register writes identical
            if (p_n !== s_n) fail("number of committed register writes", 0, p_n, s_n);
            for (i = 0; i < s_n && i < 1024; i = i + 1) begin
                if (p_log_rd[i] !== s_log_rd[i]) fail("commit rd", i, p_log_rd[i], s_log_rd[i]);
                if (p_log_v[i]  !== s_log_v[i])  fail("commit value", i, p_log_v[i], s_log_v[i]);
            end
            // 4./5. counts and cycle formula
            instr      = ref_i;
            T          = ref_t;
            S          = ref_s;
            sc_cycles  = sc_halt_cycle + 1;
            pl_cycles  = ex_halt_cycle + 3;
            exp_cycles = instr + S + 2 * T + 4;
            if (sc_halt_cycle < 0) fail("single-cycle CPU never reached the halt loop", 0, 0, 1);
            if (ex_halt_cycle < 0) fail("pipeline never reached the halt loop", 0, 0, 1);
            if (sc_cycles  !== instr)      fail("instructions (single-cycle cycles)", 0, sc_cycles, instr);
            if (redirects  !== T)          fail("taken branches/jumps (flushes)", 0, redirects, T);
            if (stalls     !== S)          fail("load-use stalls", 0, stalls, S);
            if (pl_cycles  !== exp_cycles) fail("pipeline cycles vs I+S+2T+4", 0, pl_cycles, exp_cycles);

            res_instr[n] = instr; res_s[n] = stalls; res_t[n] = redirects;
            res_sc[n] = sc_cycles; res_pl[n] = pl_cycles; res_err[n] = errors;
            $display("%0s: %0s (%0d instructions, %0d stalls, %0d flushes, %0d pipeline cycles)",
                     errors == 0 ? "ok  " : "FAIL", pname[n], instr, stalls, redirects, pl_cycles);
        end
    endtask

    integer total_errors, tot_i, tot_s, tot_t, tot_sc, tot_pl;
    initial begin
        total_errors = 0; tot_i = 0; tot_s = 0; tot_t = 0; tot_sc = 0; tot_pl = 0;
        for (k = 0; k < NPROG; k = k + 1) begin
            run_program(k);
            total_errors = total_errors + res_err[k];
        end

        $display("");
        $display("CPI comparison: CPI = cycles / instructions; formula = (I + S + 2T + 4) / I");
        $display("%12s %6s %7s %8s | %7s %7s | %7s %7s %7s", "program", "instr", "stalls", "flushes",
                 "sc cyc", "sc CPI", "pl cyc", "pl CPI", "formula");
        for (k = 0; k < NPROG; k = k + 1) begin
            $display("%12s %6d %7d %8d | %7d %7.3f | %7d %7.3f %7.3f", pname[k], res_instr[k], res_s[k], res_t[k],
                     res_sc[k], res_sc[k] * 1.0 / res_instr[k], res_pl[k], res_pl[k] * 1.0 / res_instr[k],
                     (res_instr[k] + res_s[k] + 2 * res_t[k] + 4) * 1.0 / res_instr[k]);
            tot_i = tot_i + res_instr[k]; tot_s = tot_s + res_s[k]; tot_t = tot_t + res_t[k];
            tot_sc = tot_sc + res_sc[k]; tot_pl = tot_pl + res_pl[k];
        end
        $display("%12s %6d %7d %8d | %7d %7.3f | %7d %7.3f", "all", tot_i, tot_s, tot_t,
                 tot_sc, tot_sc * 1.0 / tot_i, tot_pl, tot_pl * 1.0 / tot_i);

        if (total_errors != 0) $fatal(1, "%0d checks failed", total_errors);
        $display("");
        $display("PASS: %0d programs, pipeline matches single-cycle CPU and reference, counts and cycle formula verified", NPROG);
        $finish;
    end

    initial begin #2000000; $fatal(1, "timeout"); end
endmodule
