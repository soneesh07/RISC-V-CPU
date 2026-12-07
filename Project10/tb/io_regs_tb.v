`timescale 1ns/1ps
// IoRegs: LED (RW), SWITCH (RO), CONSOLE (WO, pulse + byte), unused register,
// word-only access, sel = 0, reset.
module IoRegs_tb;

    reg         clk = 0, rst = 0, sel = 1, mem_read = 0, mem_write = 0;
    reg  [2:0]  funct3 = 3'b010;
    reg  [31:0] addr = 0, write_data = 0, switches = 32'h0;
    wire [31:0] read_data, led_out;
    wire        led_we, console_we;
    wire [7:0]  console_data;
    integer total = 0, errors = 0, f;

    IoRegs dut(.clk(clk), .rst(rst), .sel(sel), .mem_read(mem_read), .mem_write(mem_write),
               .funct3(funct3), .addr(addr), .write_data(write_data), .read_data(read_data),
               .switches(switches), .led_out(led_out), .led_we(led_we),
               .console_we(console_we), .console_data(console_data));

    always #5 clk = ~clk;

    task expect32;
        input [31:0] got;
        input [31:0] exp;
        input [255:0] name;
    begin
        total = total + 1;
        if (got === exp) $display("PASS: %0s = %h", name, got);
        else begin errors = errors + 1; $display("FAIL: %0s got=%h expected=%h", name, got, exp); end
    end
    endtask

    // a store with the given size: set it up, look at the strobes, then clock it in
    task store;
        input [2:0]  f3;
        input [31:0] a;
        input [31:0] d;
    begin
        funct3 = f3; addr = a; write_data = d; mem_write = 1; #1;
        @(posedge clk); #1;
        mem_write = 0;
    end
    endtask

    task load;                       // combinational read, result left in read_data
        input [2:0]  f3;
        input [31:0] a;
    begin
        funct3 = f3; addr = a; mem_read = 1; #1;
    end
    endtask

    task load_done; begin mem_read = 0; end endtask

    localparam LED = 32'h10000000, SW = 32'h10000004, CON = 32'h10000008, UNU = 32'h1000000C;

    initial begin
        // reset first
        rst = 1; @(posedge clk); #1; rst = 0;
        expect32(led_out, 32'h0, "LED after reset");

        // ---- LED: write and read back (all 32 bits)
        store(3'b010, LED, 32'hA5A5F00F);
        expect32(led_out, 32'hA5A5F00F, "led_out after SW");
        load(3'b010, LED); expect32(read_data, 32'hA5A5F00F, "LW LED"); load_done;
        store(3'b010, LED, 32'h00000000);
        expect32(led_out, 32'h0, "led_out cleared");

        // ---- LED strobe: only in a store cycle
        funct3 = 3'b010; addr = LED; write_data = 32'h1; mem_write = 0; #1;
        expect32({31'b0, led_we}, 32'h0, "led_we idle");
        mem_write = 1; #1;
        expect32({31'b0, led_we}, 32'h1, "led_we during SW LED");
        expect32({31'b0, console_we}, 32'h0, "console_we during SW LED");
        mem_write = 0;

        // ---- SWITCH: follows the input, writes ignored
        switches = 32'h000000C3;
        load(3'b010, SW); expect32(read_data, 32'h000000C3, "LW SWITCH"); load_done;
        switches = 32'hFFFF0001;
        load(3'b010, SW); expect32(read_data, 32'hFFFF0001, "LW SWITCH changed"); load_done;
        store(3'b010, SW, 32'h12345678);
        load(3'b010, SW); expect32(read_data, 32'hFFFF0001, "SWITCH after SW (read only)"); load_done;
        expect32(led_out, 32'h0, "led_out unchanged by SW SWITCH");

        // ---- CONSOLE: pulse with the low byte, reads give 0, no LED change
        funct3 = 3'b010; addr = CON; write_data = 32'hFFFFFF48; mem_write = 1; #1;
        expect32({31'b0, console_we}, 32'h1, "console_we during SW CONSOLE");
        expect32({24'b0, console_data}, 32'h48, "console_data (low byte)");
        expect32({31'b0, led_we}, 32'h0, "led_we during SW CONSOLE");
        mem_write = 0; @(posedge clk); #1;
        expect32({31'b0, console_we}, 32'h0, "console_we idle after");
        expect32(led_out, 32'h0, "led_out unchanged by SW CONSOLE");
        load(3'b010, CON); expect32(read_data, 32'h0, "LW CONSOLE reads 0"); load_done;

        // ---- unused register
        store(3'b010, UNU, 32'hDEADBEEF);
        load(3'b010, UNU); expect32(read_data, 32'h0, "LW unused register"); load_done;
        expect32(led_out, 32'h0, "led_out unchanged by SW unused");

        // ---- byte / halfword access is ignored: stores do nothing, loads give 0
        store(3'b010, LED, 32'h000000A5);
        for (f = 0; f < 8; f = f + 1) begin
            if (f != 2) begin
                store(f[2:0], LED, 32'hFFFFFFFF);
                store(f[2:0], CON, 32'h00000058);
                load(f[2:0], LED); expect32(read_data, 32'h0, "non-word load LED"); load_done;
                switches = 32'h000000FF;
                load(f[2:0], SW);  expect32(read_data, 32'h0, "non-word load SWITCH"); load_done;
            end
        end
        expect32(led_out, 32'h000000A5, "LED kept after non-word stores");

        // ---- CONSOLE and the unused register read 0 even when LED (0xA5) and SWITCH (0xFF) are not 0
        load(3'b010, CON); expect32(read_data, 32'h0, "LW CONSOLE (LED, SWITCH non-zero)"); load_done;
        load(3'b010, UNU); expect32(read_data, 32'h0, "LW unused (LED, SWITCH non-zero)"); load_done;
        // ---- a store to the unused register raises no strobe
        funct3 = 3'b010; addr = UNU; write_data = 32'h00000041; mem_write = 1; #1;
        expect32({31'b0, led_we | console_we}, 32'h0, "strobes for SW unused register");
        mem_write = 0;
        funct3 = 3'b000; addr = CON; write_data = 32'h41; mem_write = 1; #1;
        expect32({31'b0, console_we}, 32'h0, "console_we for SB CONSOLE");
        funct3 = 3'b001; #1;
        expect32({31'b0, led_we | console_we}, 32'h0, "strobes for SH");
        mem_write = 0;

        // ---- mem_read = 0 returns 0
        funct3 = 3'b010; addr = LED; mem_read = 0; #1;
        expect32(read_data, 32'h0, "mem_read=0 gives 0");

        // ---- sel = 0: nothing happens
        sel = 0;
        store(3'b010, LED, 32'h11111111);
        funct3 = 3'b010; addr = CON; write_data = 32'h5A; mem_write = 1; #1;
        expect32({31'b0, led_we | console_we}, 32'h0, "strobes with sel=0");
        mem_write = 0;
        load(3'b010, LED); expect32(read_data, 32'h0, "read with sel=0"); load_done;
        sel = 1;
        expect32(led_out, 32'h000000A5, "LED unchanged while sel=0");

        // ---- reset: clears the LED register and blocks writes
        rst = 1;
        funct3 = 3'b010; addr = CON; write_data = 32'h5A; mem_write = 1; #1;
        expect32({31'b0, console_we}, 32'h0, "console_we blocked in reset");
        addr = LED; write_data = 32'h77; @(posedge clk); #1;
        expect32(led_out, 32'h0, "LED cleared by rst (store ignored)");
        mem_write = 0; rst = 0;

        $display("");
        $display("========================================");
        $display("IoRegs Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
