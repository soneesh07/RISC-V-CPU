`timescale 1ns/1ps
module DataMem_tb;

    reg         clk = 0;
    reg         mem_read = 0, mem_write = 0;
    reg  [31:0] addr = 0, write_data = 0;
    wire [31:0] read_data;
    integer total = 0, errors = 0;

    DataMem #(.DEPTH(64), .ADDR_BITS(6)) dut(
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write),
        .addr(addr), .write_data(write_data), .read_data(read_data)
    );

    always #5 clk = ~clk;

    task sw;
        input [31:0] a;
        input [31:0] d;
    begin
        addr = a; write_data = d; mem_write = 1;
        @(posedge clk); #1;
        mem_write = 0;
    end
    endtask

    task check_lw;
        input [31:0] a;
        input [31:0] expected;
    begin
        addr = a; mem_read = 1; #1;
        total = total + 1;
        if (read_data === expected) $display("PASS: LW addr=%h data=%h", a, read_data);
        else begin
            errors = errors + 1;
            $display("FAIL: LW addr=%h got=%h expected=%h", a, read_data, expected);
        end
        mem_read = 0;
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
        addr = 32'h0c; write_data = 32'hffffffff; mem_write = 0;
        @(posedge clk); #1;
        check_lw(32'h0c, 32'h00000000);

        // mem_read = 0 gives 0
        addr = 32'h00; mem_read = 0; #1;
        total = total + 1;
        if (read_data === 32'h0) $display("PASS: mem_read=0 gives 0");
        else begin errors = errors + 1; $display("FAIL: mem_read=0 gave %h", read_data); end

        // low address bits ignored (word aligned access)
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

        $display("");
        $display("========================================");
        $display("DataMem Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
