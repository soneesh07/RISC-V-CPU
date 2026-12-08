`timescale 1ns/1ps
// Part 14, Step 5: verification and CPI comparison.
//
// Runs six programs (test_prog, fib, sum_array, mul, bubble_sort, byte_ops) one after the
// other on ONE pair of CPUs: the single-cycle CPU (Rv32iCpu) and the 5-stage pipeline
// (Rv32iPipelineCpu), side by side. Between programs: reset, instruction memory refilled
// with NOPs and loaded, data memory cleared. For every program it checks:
//   1. all 32 registers and all 4096 data-memory bytes: pipeline == single-cycle CPU
//   2. final registers and data memory == the Python reference simulator (rvsim.py); the
//      files in tb/ref/ come from tools/gen_reference.py. (Registers a program never
//      writes are 'x' in the register file, so the pipeline's committed register writes are
//      replayed into a shadow register file that starts at 0.)
//   3. the sequence of committed register writes (rd, value) is identical to the
//      single-cycle CPU's: the wrong path never commits and nothing is lost
//   4. counts measured in the RTL equal the counts derived from the reference trace:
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

    // ---------------- reference (rvsim.py) for the current program ----------------
    reg [31:0] ref_regs [0:31];
    reg [31:0] ref_mem  [0:1023];
    reg [31:0] ref_meta [0:4];            // halt_pc, I, T, S, program length in words
    reg [8*100-1:0] fname;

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
        if (sc_halt_cycle < 0 && s_pc == ref_meta[0]) sc_halt_cycle = cycle;
        // the final 'j done' is in EX (jump bit set: a bubble has all controls 0)
        if (ex_halt_cycle < 0 && pl.id_ex_jump && pl.id_ex_pc == ref_meta[0]) ex_halt_cycle = cycle;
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
            $sformat(fname, "11_cpu_pipeline/tb/ref/%0s_meta.hex", pname[n]); $readmemh(fname, ref_meta);
            $readmemh(ppath[n], sc.imem.mem, 0, ref_meta[4] - 1);
            $readmemh(ppath[n], pl.imem.mem, 0, ref_meta[4] - 1);
            for (i = 0; i < 4096; i = i + 1) begin
                sc.dmem.mem[i] = 8'h00;
                pl.dmem.mem[i] = 8'h00;
            end
            $sformat(fname, "11_cpu_pipeline/tb/ref/%0s_regs.hex", pname[n]); $readmemh(fname, ref_regs);
            $sformat(fname, "11_cpu_pipeline/tb/ref/%0s_mem.hex",  pname[n]); $readmemh(fname, ref_mem);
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
            instr      = ref_meta[1];
            T          = ref_meta[2];
            S          = ref_meta[3];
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
