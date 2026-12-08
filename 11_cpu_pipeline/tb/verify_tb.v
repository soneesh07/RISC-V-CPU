`timescale 1ns/1ps
// Part 14, Step 5: verification and CPI comparison.
//
// Runs six programs (test_prog, fib, sum_array, mul, bubble_sort, byte_ops) one after the
// other on ONE pair of CPUs: the single-cycle CPU (Rv32iCpu) and the 5-stage pipeline
// (Rv32iPipelineCpu), side by side. Between programs: reset, instruction memory refilled
// with NOPs and loaded, data memory cleared. For every program it checks:
//   1. all 32 registers and all 4096 data-memory bytes: pipeline == single-cycle CPU
//   2. final registers and data memory == the expected values below, which come from the
//      Python reference simulator (09_assembler_programs/tools/rvsim.py run on the same .hex
//      files). (Registers a program never writes are 'x' in the register file, so the
//      pipeline's committed register writes are replayed into a shadow register file that
//      starts at 0.)
//   3. the sequence of committed register writes (rd, value) is identical to the
//      single-cycle CPU's: the wrong path never commits and nothing is lost
//   4. counts measured in the RTL equal the counts counted from the rvsim.py instruction trace:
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
    reg [8*64-1:0] ppath [0:NPROG-1];
    initial begin
        pname[0] = "test_prog";   ppath[0] = "08_cpu_single_cycle/tb/test_prog.hex";
        pname[1] = "fib";         ppath[1] = "09_assembler_programs/programs/fib.hex";
        pname[2] = "sum_array";   ppath[2] = "09_assembler_programs/programs/sum_array.hex";
        pname[3] = "mul";         ppath[3] = "09_assembler_programs/programs/mul.hex";
        pname[4] = "bubble_sort"; ppath[4] = "09_assembler_programs/programs/bubble_sort.hex";
        pname[5] = "byte_ops";    ppath[5] = "09_assembler_programs/programs/byte_ops.hex";
    end

    // ---------------- expected values (from rvsim.py) for the current program ----------------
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
            $readmemh(ppath[n], sc.imem.mem);
            $readmemh(ppath[n], pl.imem.mem);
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
            // 2. == rvsim.py
            for (i = 0; i < 32; i = i + 1)
                if (shadow[i] !== ref_regs[i]) fail("reg vs rvsim.py, x", i, shadow[i], ref_regs[i]);
            for (w = 0; w < 1024; w = w + 1)
                if ({pl.dmem.mem[4*w+3], pl.dmem.mem[4*w+2], pl.dmem.mem[4*w+1], pl.dmem.mem[4*w]} !== ref_mem[w])
                    fail("mem word vs rvsim.py", w, {pl.dmem.mem[4*w+3], pl.dmem.mem[4*w+2], pl.dmem.mem[4*w+1], pl.dmem.mem[4*w]}, ref_mem[w]);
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
        $display("PASS: %0d programs, pipeline matches single-cycle CPU and rvsim.py, counts and cycle formula verified", NPROG);
        $finish;
    end

    initial begin #2000000; $fatal(1, "timeout"); end
endmodule
