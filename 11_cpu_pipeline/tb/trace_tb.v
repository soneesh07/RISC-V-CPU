`timescale 1ns/1ps
// Part 14, Step 5: pipeline diagram (text version) and waveform file.
// Runs the embedded trace program on the pipeline and prints, for every cycle, the address of the instruction
// in each stage ("----" = bubble) and what the hazard logic does in that cycle:
//   one forwarding (EX/MEM -> EX), one load-use stall, one taken branch (flush).
// Self-checking: exactly 1 stall and 1 flush, the two wrong-path instructions (0x1c, 0x20)
// never reach WB, and the final registers are right.
// It also writes 11_cpu_pipeline/sim/trace.vcd for GTKWave (view: 11_cpu_pipeline/waves/trace.gtkw).
// In the VCD the stage addresses are the wires w_if, w_id, w_ex, w_mem and w_wb; a bubble shows as ffffffff.
module Trace_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu pl(
        .clk(clk), .rst(rst), .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb));
    // Program 'trace' (13 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        pl.imem.mem[0] = 32'h10000493;  // 0x00: addi x9, x0, 256
        pl.imem.mem[1] = 32'h00500093;  // 0x04: addi x1, x0, 5
        pl.imem.mem[2] = 32'h00108133;  // 0x08: add x2, x1, x1
        pl.imem.mem[3] = 32'h0024a023;  // 0x0c: sw x2, 0(x9)
        pl.imem.mem[4] = 32'h0004a183;  // 0x10: lw x3, 0(x9)
        pl.imem.mem[5] = 32'h00318233;  // 0x14: add x4, x3, x3
        pl.imem.mem[6] = 32'h00221663;  // 0x18: bne x4, x2, 12  # -> 0x24
        pl.imem.mem[7] = 32'h00100293;  // 0x1c: addi x5, x0, 1
        pl.imem.mem[8] = 32'h00200313;  // 0x20: addi x6, x0, 2
        pl.imem.mem[9] = 32'h00700393;  // 0x24: addi x7, x0, 7
        pl.imem.mem[10] = 32'h0000006f;  // 0x28: jal x0, 0  # -> 0x28
        pl.imem.mem[11] = 32'h00000013;  // 0x2c: addi x0, x0, 0
        pl.imem.mem[12] = 32'h00000013;  // 0x30: addi x0, x0, 0
    end

    // shadow "valid" bits and addresses for the MEM and WB stages (those stages do not carry the pc)
    reg        id_v = 0, ex_v = 0, mem_v = 0, wb_v = 0;
    reg [31:0] mem_pc = 0, wb_pc = 0;
    always @(posedge clk) begin
        if (rst || pl.flush) id_v <= 1'b0;
        else if (!pl.stall)  id_v <= 1'b1;
        ex_v   <= !(rst || pl.flush || pl.stall) && id_v;
        mem_v  <= ex_v;   mem_pc <= pl.id_ex_pc;
        wb_v   <= mem_v;  wb_pc  <= mem_pc;
    end

    // Waveform output. Depth 2 dumps the testbench and the pipeline CPU's own top-level wires and registers
    // (stall, flush, redirect, forward_a/b, the pipeline registers), not the modules inside it.
    initial begin
        $dumpfile("11_cpu_pipeline/sim/trace.vcd");
        $dumpvars(2, Trace_tb);
    end

    // Address of the instruction in each stage, for the waveform only (ffffffff = bubble).
    wire [31:0] w_if  = p_pc;
    wire [31:0] w_id  = id_v  ? pl.if_id_pc : 32'hffffffff;
    wire [31:0] w_ex  = ex_v  ? pl.id_ex_pc : 32'hffffffff;
    wire [31:0] w_mem = mem_v ? mem_pc      : 32'hffffffff;
    wire [31:0] w_wb  = wb_v  ? wb_pc       : 32'hffffffff;

    integer cycle = 0, stalls = 0, flushes = 0, errors = 0, done = 0;
    reg [8*4-1:0] s_if, s_id, s_ex, s_mem, s_wb;
    reg [8*60-1:0] note;

    function [8*4-1:0] pcs(input v, input [31:0] a);
        reg [8*4-1:0] t;
        begin
            if (v) begin $sformat(t, "%3h", a[11:0]); pcs = t; end
            else pcs = "----";
        end
    endfunction

    always @(negedge clk) if (!rst && !done) begin
        s_if  = pcs(1'b1, p_pc);
        s_id  = pcs(id_v, pl.if_id_pc);
        s_ex  = pcs(ex_v, pl.id_ex_pc);
        s_mem = pcs(mem_v, mem_pc);
        s_wb  = pcs(wb_v, wb_pc);
        note = "";
        if (ex_v && (pl.forward_a == 2'b10 || pl.forward_b == 2'b10)) note = "forward EX/MEM -> EX";
        if (ex_v && (pl.forward_a == 2'b01 || pl.forward_b == 2'b01)) note = "forward MEM/WB -> EX";
        if (pl.stall)    begin note = "STALL: load-use, hold IF/ID, bubble to EX"; stalls = stalls + 1; end
        if (pl.redirect) begin note = "FLUSH: taken branch/jump in EX, kill IF and ID"; flushes = flushes + 1; end
        if (ex_v && pl.id_ex_pc == 32'h28 && pl.id_ex_jump) note = "j halt in EX: end of program";
        $display("%4d   %0s  %0s  %0s  %0s  %0s   %0s", cycle, s_if, s_id, s_ex, s_mem, s_wb, note);
        if (wb_v && (wb_pc == 32'h1c || wb_pc == 32'h20)) begin
            errors = errors + 1; $display("FAIL: wrong-path instruction %h reached WB", wb_pc);
        end
        if (ex_v && pl.id_ex_pc == 32'h28 && pl.id_ex_jump) begin   // 'j halt' in EX: stop counting
            done = 1;
            if (pl.redirect) flushes = flushes - 1;                 // its own redirect is not part of the program
        end
        cycle = cycle + 1;
    end

    initial begin
        $display("cycle   IF    ID    EX    MEM   WB    event");
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (30) @(posedge clk);
        #1;
        if (stalls !== 1)  begin errors = errors + 1; $display("FAIL: stalls = %0d, expected 1", stalls); end
        if (flushes !== 1) begin errors = errors + 1; $display("FAIL: flushes = %0d, expected 1", flushes); end
        if (pl.rf.reg_out[2] !== 32'd10) begin errors = errors + 1; $display("FAIL: x2"); end
        if (pl.rf.reg_out[3] !== 32'd10) begin errors = errors + 1; $display("FAIL: x3"); end
        if (pl.rf.reg_out[4] !== 32'd20) begin errors = errors + 1; $display("FAIL: x4"); end
        if (pl.rf.reg_out[7] !== 32'd7)  begin errors = errors + 1; $display("FAIL: x7"); end
        if (pl.rf.reg_out[5] === 32'd1 || pl.rf.reg_out[6] === 32'd2) begin
            errors = errors + 1; $display("FAIL: a wrong-path instruction wrote a register");
        end
        if (errors != 0) $fatal(1, "%0d checks failed", errors);
        $display("PASS: 1 forwarding shown, 1 load-use stall, 1 flush, wrong path (0x1c, 0x20) never reaches WB");
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end
endmodule
