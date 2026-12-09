`timescale 1ns/1ps
// Part 14, Step 4: branches, jumps and flushing, compared with the single-cycle CPU.
// x31 and mem[256..259] are written only by wrong-path instructions.
module Branch_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    localparam [31:0] HALT = 32'h000000c8;
    integer i, errors = 0, total = 0, stalls = 0, flushes = 0;

    wire [31:0] s_pc, s_instr, s_wb;
    wire        s_rw;
    wire [4:0]  s_rd;
    Rv32iCpu sc(
        .clk(clk), .rst(rst),
        .dbg_pc(s_pc), .dbg_instr(s_instr),
        .dbg_reg_write(s_rw), .dbg_rd(s_rd), .dbg_wb(s_wb)
    );
    // Program 'branch' (53 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        sc.imem.mem[0] = 32'h00000f93;  // 0x00: addi x31, x0, 0
        sc.imem.mem[1] = 32'h00000793;  // 0x04: addi x15, x0, 0
        sc.imem.mem[2] = 32'h10000493;  // 0x08: addi x9, x0, 256
        sc.imem.mem[3] = 32'h00500093;  // 0x0c: addi x1, x0, 5
        sc.imem.mem[4] = 32'hfff00113;  // 0x10: addi x2, x0, -1
        sc.imem.mem[5] = 32'h00108663;  // 0x14: beq x1, x1, 12  # -> 0x20
        sc.imem.mem[6] = 32'h001f8f93;  // 0x18: addi x31, x31, 1
        sc.imem.mem[7] = 32'h0014a023;  // 0x1c: sw x1, 0(x9)
        sc.imem.mem[8] = 32'h0a109663;  // 0x20: bne x1, x1, 172  # -> 0xcc
        sc.imem.mem[9] = 32'h00300193;  // 0x24: addi x3, x0, 3
        sc.imem.mem[10] = 32'h00114663;  // 0x28: blt x2, x1, 12  # -> 0x34
        sc.imem.mem[11] = 32'h001f8f93;  // 0x2c: addi x31, x31, 1
        sc.imem.mem[12] = 32'h0014a023;  // 0x30: sw x1, 0(x9)
        sc.imem.mem[13] = 32'h08116c63;  // 0x34: bltu x2, x1, 152  # -> 0xcc
        sc.imem.mem[14] = 32'h0020d663;  // 0x38: bge x1, x2, 12  # -> 0x44
        sc.imem.mem[15] = 32'h001f8f93;  // 0x3c: addi x31, x31, 1
        sc.imem.mem[16] = 32'h0014a023;  // 0x40: sw x1, 0(x9)
        sc.imem.mem[17] = 32'h00117663;  // 0x44: bgeu x2, x1, 12  # -> 0x50
        sc.imem.mem[18] = 32'h001f8f93;  // 0x48: addi x31, x31, 1
        sc.imem.mem[19] = 32'h0014a023;  // 0x4c: sw x1, 0(x9)
        sc.imem.mem[20] = 32'h00400213;  // 0x50: addi x4, x0, 4
        sc.imem.mem[21] = 32'h00000293;  // 0x54: addi x5, x0, 0
        sc.imem.mem[22] = 32'h00128293;  // 0x58: addi x5, x5, 1
        sc.imem.mem[23] = 32'hfff20213;  // 0x5c: addi x4, x4, -1
        sc.imem.mem[24] = 32'hfe021ce3;  // 0x60: bne x4, x0, -8  # -> 0x58
        sc.imem.mem[25] = 32'h00c0036f;  // 0x64: jal x6, 12  # -> 0x70
        sc.imem.mem[26] = 32'h001f8f93;  // 0x68: addi x31, x31, 1
        sc.imem.mem[27] = 32'h0014a023;  // 0x6c: sw x1, 0(x9)
        sc.imem.mem[28] = 32'h00030393;  // 0x70: addi x7, x6, 0
        sc.imem.mem[29] = 32'h00000417;  // 0x74: auipc x8, 0x0
        sc.imem.mem[30] = 32'h01440413;  // 0x78: addi x8, x8, 20
        sc.imem.mem[31] = 32'h00040567;  // 0x7c: jalr x10, 0(x8)
        sc.imem.mem[32] = 32'h001f8f93;  // 0x80: addi x31, x31, 1
        sc.imem.mem[33] = 32'h0014a023;  // 0x84: sw x1, 0(x9)
        sc.imem.mem[34] = 32'h0014a223;  // 0x88: sw x1, 4(x9)
        sc.imem.mem[35] = 32'h0044a583;  // 0x8c: lw x11, 4(x9)
        sc.imem.mem[36] = 32'h00158663;  // 0x90: beq x11, x1, 12  # -> 0x9c
        sc.imem.mem[37] = 32'h001f8f93;  // 0x94: addi x31, x31, 1
        sc.imem.mem[38] = 32'h0014a023;  // 0x98: sw x1, 0(x9)
        sc.imem.mem[39] = 32'h00000617;  // 0x9c: auipc x12, 0x0
        sc.imem.mem[40] = 32'h01c60613;  // 0xa0: addi x12, x12, 28
        sc.imem.mem[41] = 32'h00c4a423;  // 0xa4: sw x12, 8(x9)
        sc.imem.mem[42] = 32'h0084a683;  // 0xa8: lw x13, 8(x9)
        sc.imem.mem[43] = 32'h00068767;  // 0xac: jalr x14, 0(x13)
        sc.imem.mem[44] = 32'h001f8f93;  // 0xb0: addi x31, x31, 1
        sc.imem.mem[45] = 32'h0014a023;  // 0xb4: sw x1, 0(x9)
        sc.imem.mem[46] = 32'h00c0006f;  // 0xb8: jal x0, 12  # -> 0xc4
        sc.imem.mem[47] = 32'h010007ef;  // 0xbc: jal x15, 16  # -> 0xcc
        sc.imem.mem[48] = 32'h0014a023;  // 0xc0: sw x1, 0(x9)
        sc.imem.mem[49] = 32'h01000813;  // 0xc4: addi x16, x0, 16
        sc.imem.mem[50] = 32'h0000006f;  // 0xc8: jal x0, 0  # -> 0xc8
        sc.imem.mem[51] = 32'h001f8f93;  // 0xcc: addi x31, x31, 1
        sc.imem.mem[52] = 32'hff9ff06f;  // 0xd0: jal x0, -8  # -> 0xc8
    end

    wire [31:0] p_pc, p_instr, p_wb;
    wire        p_rw;
    wire [4:0]  p_rd;
    Rv32iPipelineCpu pl(
        .clk(clk), .rst(rst),
        .dbg_pc(p_pc), .dbg_instr(p_instr),
        .dbg_reg_write(p_rw), .dbg_rd(p_rd), .dbg_wb(p_wb)
    );
    // Program 'branch' (53 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        pl.imem.mem[0] = 32'h00000f93;  // 0x00: addi x31, x0, 0
        pl.imem.mem[1] = 32'h00000793;  // 0x04: addi x15, x0, 0
        pl.imem.mem[2] = 32'h10000493;  // 0x08: addi x9, x0, 256
        pl.imem.mem[3] = 32'h00500093;  // 0x0c: addi x1, x0, 5
        pl.imem.mem[4] = 32'hfff00113;  // 0x10: addi x2, x0, -1
        pl.imem.mem[5] = 32'h00108663;  // 0x14: beq x1, x1, 12  # -> 0x20
        pl.imem.mem[6] = 32'h001f8f93;  // 0x18: addi x31, x31, 1
        pl.imem.mem[7] = 32'h0014a023;  // 0x1c: sw x1, 0(x9)
        pl.imem.mem[8] = 32'h0a109663;  // 0x20: bne x1, x1, 172  # -> 0xcc
        pl.imem.mem[9] = 32'h00300193;  // 0x24: addi x3, x0, 3
        pl.imem.mem[10] = 32'h00114663;  // 0x28: blt x2, x1, 12  # -> 0x34
        pl.imem.mem[11] = 32'h001f8f93;  // 0x2c: addi x31, x31, 1
        pl.imem.mem[12] = 32'h0014a023;  // 0x30: sw x1, 0(x9)
        pl.imem.mem[13] = 32'h08116c63;  // 0x34: bltu x2, x1, 152  # -> 0xcc
        pl.imem.mem[14] = 32'h0020d663;  // 0x38: bge x1, x2, 12  # -> 0x44
        pl.imem.mem[15] = 32'h001f8f93;  // 0x3c: addi x31, x31, 1
        pl.imem.mem[16] = 32'h0014a023;  // 0x40: sw x1, 0(x9)
        pl.imem.mem[17] = 32'h00117663;  // 0x44: bgeu x2, x1, 12  # -> 0x50
        pl.imem.mem[18] = 32'h001f8f93;  // 0x48: addi x31, x31, 1
        pl.imem.mem[19] = 32'h0014a023;  // 0x4c: sw x1, 0(x9)
        pl.imem.mem[20] = 32'h00400213;  // 0x50: addi x4, x0, 4
        pl.imem.mem[21] = 32'h00000293;  // 0x54: addi x5, x0, 0
        pl.imem.mem[22] = 32'h00128293;  // 0x58: addi x5, x5, 1
        pl.imem.mem[23] = 32'hfff20213;  // 0x5c: addi x4, x4, -1
        pl.imem.mem[24] = 32'hfe021ce3;  // 0x60: bne x4, x0, -8  # -> 0x58
        pl.imem.mem[25] = 32'h00c0036f;  // 0x64: jal x6, 12  # -> 0x70
        pl.imem.mem[26] = 32'h001f8f93;  // 0x68: addi x31, x31, 1
        pl.imem.mem[27] = 32'h0014a023;  // 0x6c: sw x1, 0(x9)
        pl.imem.mem[28] = 32'h00030393;  // 0x70: addi x7, x6, 0
        pl.imem.mem[29] = 32'h00000417;  // 0x74: auipc x8, 0x0
        pl.imem.mem[30] = 32'h01440413;  // 0x78: addi x8, x8, 20
        pl.imem.mem[31] = 32'h00040567;  // 0x7c: jalr x10, 0(x8)
        pl.imem.mem[32] = 32'h001f8f93;  // 0x80: addi x31, x31, 1
        pl.imem.mem[33] = 32'h0014a023;  // 0x84: sw x1, 0(x9)
        pl.imem.mem[34] = 32'h0014a223;  // 0x88: sw x1, 4(x9)
        pl.imem.mem[35] = 32'h0044a583;  // 0x8c: lw x11, 4(x9)
        pl.imem.mem[36] = 32'h00158663;  // 0x90: beq x11, x1, 12  # -> 0x9c
        pl.imem.mem[37] = 32'h001f8f93;  // 0x94: addi x31, x31, 1
        pl.imem.mem[38] = 32'h0014a023;  // 0x98: sw x1, 0(x9)
        pl.imem.mem[39] = 32'h00000617;  // 0x9c: auipc x12, 0x0
        pl.imem.mem[40] = 32'h01c60613;  // 0xa0: addi x12, x12, 28
        pl.imem.mem[41] = 32'h00c4a423;  // 0xa4: sw x12, 8(x9)
        pl.imem.mem[42] = 32'h0084a683;  // 0xa8: lw x13, 8(x9)
        pl.imem.mem[43] = 32'h00068767;  // 0xac: jalr x14, 0(x13)
        pl.imem.mem[44] = 32'h001f8f93;  // 0xb0: addi x31, x31, 1
        pl.imem.mem[45] = 32'h0014a023;  // 0xb4: sw x1, 0(x9)
        pl.imem.mem[46] = 32'h00c0006f;  // 0xb8: jal x0, 12  # -> 0xc4
        pl.imem.mem[47] = 32'h010007ef;  // 0xbc: jal x15, 16  # -> 0xcc
        pl.imem.mem[48] = 32'h0014a023;  // 0xc0: sw x1, 0(x9)
        pl.imem.mem[49] = 32'h01000813;  // 0xc4: addi x16, x0, 16
        pl.imem.mem[50] = 32'h0000006f;  // 0xc8: jal x0, 0  # -> 0xc8
        pl.imem.mem[51] = 32'h001f8f93;  // 0xcc: addi x31, x31, 1
        pl.imem.mem[52] = 32'hff9ff06f;  // 0xd0: jal x0, -8  # -> 0xc8
    end

    // Waveform output for GTKWave (view: 11_cpu_pipeline/waves/branch.gtkw). Depth 2 dumps the testbench and the
    // top-level wires and registers of both CPUs. w_if ... w_wb are the instruction address in each pipeline stage
    // (ffffffff = bubble).
    initial begin
        $dumpfile("11_cpu_pipeline/sim/branch.vcd");
        $dumpvars(2, Branch_tb);
    end
    reg        id_v = 0, ex_v = 0, mem_v = 0, wb_v = 0;
    reg [31:0] mem_pc = 0, wb_pc = 0;
    always @(posedge clk) begin
        if (rst || pl.flush) id_v <= 1'b0;
        else if (!pl.stall)  id_v <= 1'b1;
        ex_v   <= !(rst || pl.flush || pl.stall) && id_v;
        mem_v  <= ex_v;   mem_pc <= pl.id_ex_pc;
        wb_v   <= mem_v;  wb_pc  <= mem_pc;
    end
    wire [31:0] w_if  = p_pc;
    wire [31:0] w_id  = id_v  ? pl.if_id_pc : 32'hffffffff;
    wire [31:0] w_ex  = ex_v  ? pl.id_ex_pc : 32'hffffffff;
    wire [31:0] w_mem = mem_v ? mem_pc      : 32'hffffffff;
    wire [31:0] w_wb  = wb_v  ? wb_pc       : 32'hffffffff;

    // count stalls and flushes until the halt loop first reaches EX
    reg done = 0;
    always @(negedge clk) if (!rst && !done) begin
        if (pl.id_ex_jump && pl.id_ex_pc == HALT) done = 1;
        else begin
            if (pl.stall) stalls = stalls + 1;
            if (pl.flush) flushes = flushes + 1;
        end
    end

    task check(input [255:0] name, input integer idx, input [31:0] got, input [31:0] exp);
        begin
            total = total + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s %0d: got %h expected %h", name, idx, got, exp);
            end
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        #1 rst = 0;
        repeat (200) @(posedge clk);
        #1;
        for (i = 0; i < 32; i = i + 1)
            check("reg vs single-cycle", i, pl.rf.reg_out[i], sc.rf.reg_out[i]);
        for (i = 0; i < 4096; i = i + 1)
            check("mem vs single-cycle", i, pl.dmem.mem[i], sc.dmem.mem[i]);
        check("wrong-path x", 31, pl.rf.reg_out[31], 0);
        check("wrong-path link x", 15, pl.rf.reg_out[15], 0);
        for (i = 256; i < 260; i = i + 1)
            check("wrong-path store", i, pl.dmem.mem[i], 0);
        check("x", 3,  pl.rf.reg_out[3],  3);
        check("x", 5,  pl.rf.reg_out[5],  4);
        check("link x7", 7, pl.rf.reg_out[7], pl.rf.reg_out[6]);
        check("x", 11, pl.rf.reg_out[11], 5);
        check("x", 16, pl.rf.reg_out[16], 16);
        check("halted", 0, {31'd0, done}, 1);
        check("stall cycles", 0, stalls, 2);
        check("flushes", 0, flushes, 12);
        if (errors != 0) $fatal(1, "%0d of %0d checks failed", errors, total);
        $display("PASS: %0d checks, %0d flushes, %0d stalls, no wrong-path commit, matches single-cycle CPU", total, flushes, stalls);
        $finish;
    end

    initial begin #100000; $fatal(1, "timeout"); end

endmodule
