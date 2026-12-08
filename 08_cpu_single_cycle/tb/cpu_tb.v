`timescale 1ns/1ps
// End-to-end test of Rv32iCpu: runs the test program embedded below (machine code with its assembly in the comments).
// Every register write that the CPU commits is recorded in a shadow register
// file; at the end the shadow registers, the two stored words in data memory
// and the final PC are compared with values from an external RV32I reference (not in this repository).
module Rv32iCpu_tb;

    reg         clk = 0;
    reg         rst = 1;
    wire [31:0] dbg_pc, dbg_instr, dbg_wb;
    wire        dbg_reg_write;
    wire [4:0]  dbg_rd;

    reg  [31:0] shadow   [0:31];
    reg  [31:0] expected [0:31];
    integer i, cycles, total = 0, errors = 0;

    Rv32iCpu dut(
        .clk(clk), .rst(rst),
        .dbg_pc(dbg_pc), .dbg_instr(dbg_instr),
        .dbg_reg_write(dbg_reg_write), .dbg_rd(dbg_rd), .dbg_wb(dbg_wb)
    );
    // Program 'test_prog' (54 words). The rest of the instruction memory stays NOP.
    initial begin
        #1;  // after InstrMem's own initial block has filled the memory with NOPs
        dut.imem.mem[0] = 32'h00500013;  // 0x00: addi x0, x0, 5
        dut.imem.mem[1] = 32'h00a00093;  // 0x04: addi x1, x0, 10
        dut.imem.mem[2] = 32'h01400113;  // 0x08: addi x2, x0, 20
        dut.imem.mem[3] = 32'h002081b3;  // 0x0c: add x3, x1, x2
        dut.imem.mem[4] = 32'h40110233;  // 0x10: sub x4, x2, x1
        dut.imem.mem[5] = 32'h0020f2b3;  // 0x14: and x5, x1, x2
        dut.imem.mem[6] = 32'h0020e333;  // 0x18: or x6, x1, x2
        dut.imem.mem[7] = 32'h0020c3b3;  // 0x1c: xor x7, x1, x2
        dut.imem.mem[8] = 32'h00309413;  // 0x20: slli x8, x1, 3
        dut.imem.mem[9] = 32'h00245493;  // 0x24: srli x9, x8, 2
        dut.imem.mem[10] = 32'hff000513;  // 0x28: addi x10, x0, -16
        dut.imem.mem[11] = 32'h40255593;  // 0x2c: srai x11, x10, 2
        dut.imem.mem[12] = 32'h00152633;  // 0x30: slt x12, x10, x1
        dut.imem.mem[13] = 32'h001536b3;  // 0x34: sltu x13, x10, x1
        dut.imem.mem[14] = 32'h12345737;  // 0x38: lui x14, 0x12345
        dut.imem.mem[15] = 32'h00001797;  // 0x3c: auipc x15, 0x1
        dut.imem.mem[16] = 32'h10000813;  // 0x40: addi x16, x0, 256
        dut.imem.mem[17] = 32'h00382023;  // 0x44: sw x3, 0(x16)
        dut.imem.mem[18] = 32'h00e82223;  // 0x48: sw x14, 4(x16)
        dut.imem.mem[19] = 32'h00082883;  // 0x4c: lw x17, 0(x16)
        dut.imem.mem[20] = 32'h00482903;  // 0x50: lw x18, 4(x16)
        dut.imem.mem[21] = 32'h00108463;  // 0x54: beq x1, x1, 8  # -> 0x5c
        dut.imem.mem[22] = 32'h06300993;  // 0x58: addi x19, x0, 99
        dut.imem.mem[23] = 32'h00209463;  // 0x5c: bne x1, x2, 8  # -> 0x64
        dut.imem.mem[24] = 32'h06300993;  // 0x60: addi x19, x0, 99
        dut.imem.mem[25] = 32'h00154463;  // 0x64: blt x10, x1, 8  # -> 0x6c
        dut.imem.mem[26] = 32'h06300993;  // 0x68: addi x19, x0, 99
        dut.imem.mem[27] = 32'h00a0d463;  // 0x6c: bge x1, x10, 8  # -> 0x74
        dut.imem.mem[28] = 32'h06300993;  // 0x70: addi x19, x0, 99
        dut.imem.mem[29] = 32'h00a0e463;  // 0x74: bltu x1, x10, 8  # -> 0x7c
        dut.imem.mem[30] = 32'h06300993;  // 0x78: addi x19, x0, 99
        dut.imem.mem[31] = 32'h00157463;  // 0x7c: bgeu x10, x1, 8  # -> 0x84
        dut.imem.mem[32] = 32'h06300993;  // 0x80: addi x19, x0, 99
        dut.imem.mem[33] = 32'h00208463;  // 0x84: beq x1, x2, 8  # -> 0x8c
        dut.imem.mem[34] = 32'h00700a13;  // 0x88: addi x20, x0, 7
        dut.imem.mem[35] = 32'h00109463;  // 0x8c: bne x1, x1, 8  # -> 0x94
        dut.imem.mem[36] = 32'h00800a93;  // 0x90: addi x21, x0, 8
        dut.imem.mem[37] = 32'h00800b6f;  // 0x94: jal x22, 8  # -> 0x9c
        dut.imem.mem[38] = 32'h06300993;  // 0x98: addi x19, x0, 99
        dut.imem.mem[39] = 32'h00500b93;  // 0x9c: addi x23, x0, 5
        dut.imem.mem[40] = 32'h0ac00c13;  // 0xa0: addi x24, x0, 172
        dut.imem.mem[41] = 32'h000c0ce7;  // 0xa4: jalr x25, 0(x24)
        dut.imem.mem[42] = 32'h06300993;  // 0xa8: addi x19, x0, 99
        dut.imem.mem[43] = 32'h02a00d13;  // 0xac: addi x26, x0, 42
        dut.imem.mem[44] = 32'h0bd00d93;  // 0xb0: addi x27, x0, 189
        dut.imem.mem[45] = 32'h000d8e67;  // 0xb4: jalr x28, 0(x27)
        dut.imem.mem[46] = 32'h06300993;  // 0xb8: addi x19, x0, 99
        dut.imem.mem[47] = 32'h04d00e93;  // 0xbc: addi x29, x0, 77
        dut.imem.mem[48] = 32'h00500f13;  // 0xc0: addi x30, x0, 5
        dut.imem.mem[49] = 32'h00000f93;  // 0xc4: addi x31, x0, 0
        dut.imem.mem[50] = 32'h01ef8fb3;  // 0xc8: add x31, x31, x30
        dut.imem.mem[51] = 32'hffff0f13;  // 0xcc: addi x30, x30, -1
        dut.imem.mem[52] = 32'hfe0f1ce3;  // 0xd0: bne x30, x0, -8  # -> 0xc8
        dut.imem.mem[53] = 32'h0000006f;  // 0xd4: jal x0, 0  # -> 0xd4
    end

    always #5 clk = ~clk;

    // Waveform dump for GTKWave (see 08_cpu_single_cycle/waves/). Depth 2 = this testbench
    // plus the CPU's own top-level wires; deeper levels dump every gate in the
    // register file and the VCD grows to ~10 MB.
    initial begin
        $dumpfile("08_cpu_single_cycle/sim/cpu.vcd");
        $dumpvars(2, Rv32iCpu_tb);
    end

    // A VCD cannot dump an array, so name each register of the register file.
    wire [31:0] x0 = dut.rf.reg_out[0];
    wire [31:0] x1 = dut.rf.reg_out[1];
    wire [31:0] x2 = dut.rf.reg_out[2];
    wire [31:0] x3 = dut.rf.reg_out[3];
    wire [31:0] x4 = dut.rf.reg_out[4];
    wire [31:0] x5 = dut.rf.reg_out[5];
    wire [31:0] x6 = dut.rf.reg_out[6];
    wire [31:0] x7 = dut.rf.reg_out[7];
    wire [31:0] x8 = dut.rf.reg_out[8];
    wire [31:0] x9 = dut.rf.reg_out[9];
    wire [31:0] x10 = dut.rf.reg_out[10];
    wire [31:0] x11 = dut.rf.reg_out[11];
    wire [31:0] x12 = dut.rf.reg_out[12];
    wire [31:0] x13 = dut.rf.reg_out[13];
    wire [31:0] x14 = dut.rf.reg_out[14];
    wire [31:0] x15 = dut.rf.reg_out[15];
    wire [31:0] x16 = dut.rf.reg_out[16];
    wire [31:0] x17 = dut.rf.reg_out[17];
    wire [31:0] x18 = dut.rf.reg_out[18];
    wire [31:0] x19 = dut.rf.reg_out[19];
    wire [31:0] x20 = dut.rf.reg_out[20];
    wire [31:0] x21 = dut.rf.reg_out[21];
    wire [31:0] x22 = dut.rf.reg_out[22];
    wire [31:0] x23 = dut.rf.reg_out[23];
    wire [31:0] x24 = dut.rf.reg_out[24];
    wire [31:0] x25 = dut.rf.reg_out[25];
    wire [31:0] x26 = dut.rf.reg_out[26];
    wire [31:0] x27 = dut.rf.reg_out[27];
    wire [31:0] x28 = dut.rf.reg_out[28];
    wire [31:0] x29 = dut.rf.reg_out[29];
    wire [31:0] x30 = dut.rf.reg_out[30];
    wire [31:0] x31 = dut.rf.reg_out[31];

    task check;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] name;
    begin
        total = total + 1;
        if (got === exp) $display("PASS: %0s = %h", name, got);
        else begin
            errors = errors + 1;
            $display("FAIL: %0s got=%h expected=%h", name, got, exp);
        end
    end
    endtask

    initial begin
        for (i = 0; i < 32; i = i + 1) shadow[i] = 32'h0;
        expected[0] = 32'h00000000;
        expected[1] = 32'h0000000a;
        expected[2] = 32'h00000014;
        expected[3] = 32'h0000001e;
        expected[4] = 32'h0000000a;
        expected[5] = 32'h00000000;
        expected[6] = 32'h0000001e;
        expected[7] = 32'h0000001e;
        expected[8] = 32'h00000050;
        expected[9] = 32'h00000014;
        expected[10] = 32'hfffffff0;
        expected[11] = 32'hfffffffc;
        expected[12] = 32'h00000001;
        expected[13] = 32'h00000000;
        expected[14] = 32'h12345000;
        expected[15] = 32'h0000103c;
        expected[16] = 32'h00000100;
        expected[17] = 32'h0000001e;
        expected[18] = 32'h12345000;
        expected[19] = 32'h00000000;
        expected[20] = 32'h00000007;
        expected[21] = 32'h00000008;
        expected[22] = 32'h00000098;
        expected[23] = 32'h00000005;
        expected[24] = 32'h000000ac;
        expected[25] = 32'h000000a8;
        expected[26] = 32'h0000002a;
        expected[27] = 32'h000000bd;
        expected[28] = 32'h000000b8;
        expected[29] = 32'h0000004d;
        expected[30] = 32'h00000000;
        expected[31] = 32'h0000000f;

        // reset for a few clock edges
        repeat (3) @(posedge clk);
        #1 rst = 0;

        for (cycles = 0; cycles < 61; cycles = cycles + 1) begin
            @(negedge clk);   // control/datapath signals are stable mid-cycle
            if (dbg_reg_write && dbg_rd != 5'd0) shadow[dbg_rd] = dbg_wb;
            @(posedge clk);
        end
        #1;

        for (i = 0; i < 32; i = i + 1) begin
            total = total + 1;
            if (shadow[i] === expected[i]) $display("PASS: x%0d = %h", i, shadow[i]);
            else begin
                errors = errors + 1;
                $display("FAIL: x%0d got=%h expected=%h", i, shadow[i], expected[i]);
            end
        end

        check({dut.dmem.mem[32'h103], dut.dmem.mem[32'h102], dut.dmem.mem[32'h101], dut.dmem.mem[32'h100]}, 32'h0000001e, "mem[0x100] (sw x3)");
        check({dut.dmem.mem[32'h107], dut.dmem.mem[32'h106], dut.dmem.mem[32'h105], dut.dmem.mem[32'h104]}, 32'h12345000, "mem[0x104] (sw x14)");
        check(dbg_pc, 32'h000000d4, "final PC (halt loop)");

        $display("");
        $display("========================================");
        $display("Rv32iCpu Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
