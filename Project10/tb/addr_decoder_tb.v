`timescale 1ns/1ps
// AddrDecoder: RAM at 0x0000_0000-0x0000_0FFF, I/O at 0x1000_0000-0x1000_000F,
// everything else unmapped. Checks the edges of both regions, every single-bit
// address, the places where a sloppy decoder would alias (0x1000, 0x1000_0010,
// 0x8000_0000 ...) and many random addresses against a plain range comparison.
module AddrDecoder_tb;

    reg  [31:0] addr = 0;
    wire sel_ram, sel_io;
    integer total = 0, errors = 0, i, seed = 13;

    AddrDecoder dut(.addr(addr), .sel_ram(sel_ram), .sel_io(sel_io));

    task check;
        input [31:0] a;
        input        exp_ram;
        input        exp_io;
    begin
        addr = a; #1;
        total = total + 1;
        if (sel_ram === exp_ram && sel_io === exp_io) begin
            // quiet for the many generated checks, PASS lines only for the table
        end else begin
            errors = errors + 1;
            $display("FAIL: addr=%h sel_ram=%b sel_io=%b expected %b %b", a, sel_ram, sel_io, exp_ram, exp_io);
        end
    end
    endtask

    task show;
        input [31:0] a;
        input        exp_ram;
        input        exp_io;
    begin
        check(a, exp_ram, exp_io);
        $display("PASS: addr=%h -> ram=%b io=%b", a, exp_ram, exp_io);
    end
    endtask

    // independent reference: plain range comparisons
    reg ref_ram, ref_io;
    task check_ref;
        input [31:0] a;
    begin
        ref_ram = (a <= 32'h00000FFF);
        ref_io  = (a >= 32'h10000000) && (a <= 32'h1000000F);
        check(a, ref_ram, ref_io);
    end
    endtask

    initial begin
        // ---- RAM edges
        show(32'h00000000, 1, 0);
        show(32'h00000004, 1, 0);
        show(32'h00000600, 1, 0);
        show(32'h00000FFC, 1, 0);
        show(32'h00000FFF, 1, 0);
        // just past RAM: unmapped (must not wrap into RAM)
        show(32'h00001000, 0, 0);
        show(32'h00001600, 0, 0);
        show(32'h0000FFFF, 0, 0);
        show(32'h00010000, 0, 0);
        show(32'h0FFFFFFF, 0, 0);
        // ---- I/O edges
        show(32'h10000000, 0, 1);   // LED
        show(32'h10000004, 0, 1);   // SWITCH
        show(32'h10000008, 0, 1);   // CONSOLE
        show(32'h1000000C, 0, 1);   // unused register
        show(32'h1000000F, 0, 1);
        show(32'h10000010, 0, 0);   // just past the I/O block
        show(32'h10000600, 0, 0);   // would alias if the decoder ignored the middle bits
        show(32'h10001000, 0, 0);
        show(32'h0FFFFFFC, 0, 0);   // just below the I/O block
        // ---- other
        show(32'h11000000, 0, 0);
        show(32'h20000000, 0, 0);
        show(32'h80000000, 0, 0);
        show(32'h80000600, 0, 0);   // RAM address with the top bit set: must not hit RAM
        show(32'hFFFFFFFF, 0, 0);

        // ---- every single-bit address
        for (i = 0; i < 32; i = i + 1) check_ref(32'h1 << i);
        // ---- every single-bit address on top of the I/O base and the RAM base
        for (i = 0; i < 32; i = i + 1) begin
            check_ref(32'h10000000 | (32'h1 << i));
            check_ref(32'h00000600 | (32'h1 << i));
        end
        // ---- random addresses, random addresses near the two regions
        for (i = 0; i < 20000; i = i + 1) begin
            check_ref($random(seed));
            check_ref(32'h00000000 + ($random(seed) & 32'h00001FFF));
            check_ref(32'h10000000 + ($random(seed) & 32'h0000001F));
            check_ref(32'h10000000 ^ (32'h1 << ($random(seed) & 31)));
        end
        // never both selected
        for (i = 0; i < 2000; i = i + 1) begin
            addr = $random(seed); #1;
            total = total + 1;
            if (sel_ram && sel_io) begin errors = errors + 1; $display("FAIL: both selected at %h", addr); end
        end

        $display("");
        $display("========================================");
        $display("AddrDecoder Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
