`timescale 1ns/1ps
// DataMem: word access (LW/SW) plus byte and halfword access (LB LH LBU LHU SB SH).
// funct3: 000 B, 001 H, 010 W, 100 BU, 101 HU.
// Expected values were worked out with a small Python model, not copied from the RTL.
module DataMem_tb;

    reg         clk = 0;
    reg         mem_read = 0, mem_write = 0;
    reg  [2:0]  funct3 = 3'b010;
    reg  [31:0] addr = 0, write_data = 0;
    wire [31:0] read_data;
    integer total = 0, errors = 0;
    integer f;

    DataMem #(.DEPTH(64), .ADDR_BITS(6)) dut(
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write), .funct3(funct3),
        .addr(addr), .write_data(write_data), .read_data(read_data)
    );

    always #5 clk = ~clk;

    // one store of the given size (funct3), one clock edge
    task store;
        input [2:0]  f3;
        input [31:0] a;
        input [31:0] d;
    begin
        funct3 = f3; addr = a; write_data = d; mem_write = 1;
        @(posedge clk); #1;
        mem_write = 0;
    end
    endtask

    task sw; input [31:0] a; input [31:0] d; begin store(3'b010, a, d); end endtask
    task sh; input [31:0] a; input [31:0] d; begin store(3'b001, a, d); end endtask
    task sb; input [31:0] a; input [31:0] d; begin store(3'b000, a, d); end endtask

    // one load of the given size, compared with the expected value
    task check_load;
        input [2:0]  f3;
        input [31:0] a;
        input [31:0] expected;
        input [23:0] name;
    begin
        funct3 = f3; addr = a; mem_read = 1; #1;
        total = total + 1;
        if (read_data === expected) $display("PASS: %0s addr=%h data=%h", name, a, read_data);
        else begin
            errors = errors + 1;
            $display("FAIL: %0s addr=%h got=%h expected=%h", name, a, read_data, expected);
        end
        mem_read = 0;
    end
    endtask

    task check_lw;
        input [31:0] a;
        input [31:0] expected;
    begin
        check_load(3'b010, a, expected, "LW");
    end
    endtask

    task check_byte;
        input [31:0] idx;
        input [7:0]  expected;
    begin
        total = total + 1;
        if (dut.mem[idx] === expected) $display("PASS: byte[%0d]=%h", idx, expected);
        else begin
            errors = errors + 1;
            $display("FAIL: byte[%0d] got=%h expected=%h", idx, dut.mem[idx], expected);
        end
    end
    endtask

    initial begin
        // ================= word access (the original tests) =================
        // memory starts at 0
        check_lw(32'h00, 32'h00000000);

        // SW then LW
        sw(32'h00, 32'h12345678);
        check_lw(32'h00, 32'h12345678);

        // little-endian byte layout
        check_byte(0, 8'h78);
        check_byte(1, 8'h56);
        check_byte(2, 8'h34);
        check_byte(3, 8'h12);

        // neighbouring words are untouched
        sw(32'h04, 32'hdeadbeef);
        check_lw(32'h00, 32'h12345678);
        check_lw(32'h04, 32'hdeadbeef);
        check_lw(32'h08, 32'h00000000);

        // overwrite
        sw(32'h00, 32'hcafebabe);
        check_lw(32'h00, 32'hcafebabe);

        // mem_write = 0 must not write (even with a clock edge)
        funct3 = 3'b010;
        addr = 32'h0c; write_data = 32'hffffffff; mem_write = 0;
        @(posedge clk); #1;
        check_lw(32'h0c, 32'h00000000);

        // mem_read = 0 gives 0
        addr = 32'h00; mem_read = 0; #1;
        total = total + 1;
        if (read_data === 32'h0) $display("PASS: mem_read=0 gives 0");
        else begin errors = errors + 1; $display("FAIL: mem_read=0 gave %h", read_data); end

        // low address bits ignored by LW
        check_lw(32'h01, 32'hcafebabe);
        check_lw(32'h07, 32'hdeadbeef);

        // all-ones / zero / sign-bit patterns
        sw(32'h10, 32'hffffffff);
        sw(32'h14, 32'h80000000);
        sw(32'h18, 32'h00000001);
        check_lw(32'h10, 32'hffffffff);
        check_lw(32'h14, 32'h80000000);
        check_lw(32'h18, 32'h00000001);

        // last word in memory
        sw(32'h3c, 32'h0badf00d);
        check_lw(32'h3c, 32'h0badf00d);

        // ================= byte / halfword loads =================
        // ---- loads: sign / zero extension on every lane
        // pattern A = 0x80FF7F01: bytes 01 7F FF 80 (sign bit set only in the top two lanes)
        sw(32'h08, 32'h80ff7f01);
        check_load(3'b000, 32'h08, 32'h00000001, "LB");
        check_load(3'b000, 32'h09, 32'h0000007f, "LB");
        check_load(3'b000, 32'h0a, 32'hffffffff, "LB");
        check_load(3'b000, 32'h0b, 32'hffffff80, "LB");
        check_load(3'b100, 32'h08, 32'h00000001, "LBU");
        check_load(3'b100, 32'h09, 32'h0000007f, "LBU");
        check_load(3'b100, 32'h0a, 32'h000000ff, "LBU");
        check_load(3'b100, 32'h0b, 32'h00000080, "LBU");
        check_load(3'b001, 32'h08, 32'h00007f01, "LH");
        check_load(3'b001, 32'h0a, 32'hffff80ff, "LH");
        check_load(3'b101, 32'h08, 32'h00007f01, "LHU");
        check_load(3'b101, 32'h0a, 32'h000080ff, "LHU");
        check_load(3'b010, 32'h08, 32'h80ff7f01, "LW");
        // pattern B = 0x80017FFF: halves 7FFF (positive) and 8001 (negative)
        sw(32'h0c, 32'h80017fff);
        check_load(3'b000, 32'h0c, 32'hffffffff, "LB");
        check_load(3'b000, 32'h0d, 32'h0000007f, "LB");
        check_load(3'b000, 32'h0e, 32'h00000001, "LB");
        check_load(3'b000, 32'h0f, 32'hffffff80, "LB");
        check_load(3'b100, 32'h0c, 32'h000000ff, "LBU");
        check_load(3'b100, 32'h0d, 32'h0000007f, "LBU");
        check_load(3'b100, 32'h0e, 32'h00000001, "LBU");
        check_load(3'b100, 32'h0f, 32'h00000080, "LBU");
        check_load(3'b001, 32'h0c, 32'h00007fff, "LH");
        check_load(3'b001, 32'h0e, 32'hffff8001, "LH");
        check_load(3'b101, 32'h0c, 32'h00007fff, "LHU");
        check_load(3'b101, 32'h0e, 32'h00008001, "LHU");
        check_load(3'b010, 32'h0c, 32'h80017fff, "LW");
        // ---- misaligned loads use the aligned address below (halfword: addr[0] ignored, word: addr[1:0] ignored)
        check_load(3'b001, 32'h09, 32'h00007f01, "LH");  // addr offset 1
        check_load(3'b001, 32'h0b, 32'hffff80ff, "LH");  // addr offset 3
        check_load(3'b101, 32'h09, 32'h00007f01, "LHU");  // addr offset 1
        check_load(3'b101, 32'h0b, 32'h000080ff, "LHU");  // addr offset 3
        check_load(3'b010, 32'h09, 32'h80ff7f01, "LW");  // addr offset 1
        check_load(3'b010, 32'h0a, 32'h80ff7f01, "LW");  // addr offset 2
        check_load(3'b010, 32'h0b, 32'h80ff7f01, "LW");  // addr offset 3

        // ================= byte stores =================
        // ---- SB: each lane in turn; only the low 8 bits of rs2 are stored
        sw(32'h20, 32'h00000000);
        sw(32'h1c, 32'ha5a5a5a5);   // neighbours must stay untouched
        sw(32'h24, 32'ha5a5a5a5);
        sb(32'h20, 32'hffffff11);
        check_lw(32'h20, 32'h00000011);
        sb(32'h21, 32'hffffff22);
        check_lw(32'h20, 32'h00002211);
        sb(32'h22, 32'hffffff33);
        check_lw(32'h20, 32'h00332211);
        sb(32'h23, 32'hffffff44);
        check_lw(32'h20, 32'h44332211);
        check_lw(32'h1c, 32'ha5a5a5a5);
        check_lw(32'h24, 32'ha5a5a5a5);
        // SB on a non-zero word changes exactly one byte
        sw(32'h20, 32'h89abcdef);
        sb(32'h22, 32'h12345600);
        check_lw(32'h20, 32'h8900cdef);
        sb(32'h20, 32'h123456ff);
        check_lw(32'h20, 32'h8900cdff);

        // ================= halfword stores =================
        // ---- SH: both halves; only the low 16 bits of rs2 are stored
        sw(32'h30, 32'h00000000);
        sw(32'h2c, 32'h5a5a5a5a);   // neighbours must stay untouched
        sw(32'h34, 32'h5a5a5a5a);
        sh(32'h30, 32'haaaa1234);
        check_lw(32'h30, 32'h00001234);
        sh(32'h32, 32'hbbbb5678);
        check_lw(32'h30, 32'h56781234);
        check_lw(32'h2c, 32'h5a5a5a5a);
        check_lw(32'h34, 32'h5a5a5a5a);
        // SH on a non-zero word changes exactly one half
        sw(32'h30, 32'h89abcdef);
        sh(32'h32, 32'h00000000);
        check_lw(32'h30, 32'h0000cdef);
        sh(32'h30, 32'h0000ffff);
        check_lw(32'h30, 32'h0000ffff);

        // ================= misaligned halfword / word stores =================
        // ---- misaligned stores use the aligned address below
        sw(32'h38, 32'h00000000);
        sh(32'h39, 32'h0000a1b2);   // offset 1 -> lower half
        check_lw(32'h38, 32'h0000a1b2);
        sh(32'h3b, 32'h0000c3d4);   // offset 3 -> upper half
        check_lw(32'h38, 32'hc3d4a1b2);
        sw(32'h39, 32'h11223344);   // offset 1 -> whole word at 0x38
        check_lw(32'h38, 32'h11223344);
        sw(32'h3a, 32'h55667788);   // offset 2
        check_lw(32'h38, 32'h55667788);
        sw(32'h3b, 32'h99aabbcc);   // offset 3
        check_lw(32'h38, 32'h99aabbcc);

        // ================= mem_read = 0 returns 0 for every size =================
        sw(32'h08, 32'h80ff7f01);
        for (f = 0; f < 8; f = f + 1) begin
            funct3 = f[2:0]; addr = 32'h08; mem_read = 0; #1;
            total = total + 1;
            if (read_data === 32'h0) $display("PASS: mem_read=0 gives 0 (funct3=%b)", f[2:0]);
            else begin
                errors = errors + 1;
                $display("FAIL: mem_read=0 funct3=%b gave %h", f[2:0], read_data);
            end
        end

        // ================= mem_write = 0 writes nothing, for every size =================
        sw(32'h28, 32'h13579bdf);
        for (f = 0; f < 8; f = f + 1) begin
            funct3 = f[2:0]; addr = 32'h28; write_data = 32'hffffffff; mem_write = 0;
            @(posedge clk); #1;
        end
        check_lw(32'h28, 32'h13579bdf);

        // ================= invalid funct3 =================
        // loads with funct3 011, 110, 111 return 0 (word is not zero)
        check_load(3'b011, 32'h08, 32'h00000000, "L011");
        check_load(3'b110, 32'h08, 32'h00000000, "L110");
        check_load(3'b111, 32'h08, 32'h00000000, "L111");
        // stores with funct3 011, 100, 101, 110, 111 write nothing
        store(3'b011, 32'h08, 32'hffffffff);
        store(3'b100, 32'h08, 32'hffffffff);
        store(3'b101, 32'h08, 32'hffffffff);
        store(3'b110, 32'h08, 32'hffffffff);
        store(3'b111, 32'h08, 32'hffffffff);
        check_lw(32'h08, 32'h80ff7f01);

        $display("");
        $display("========================================");
        $display("DataMem Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
