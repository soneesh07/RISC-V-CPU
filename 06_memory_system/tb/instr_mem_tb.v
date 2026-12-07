`timescale 1ns/1ps
module InstrMem_tb;

    reg  [31:0] addr;
    wire [31:0] instr, instr_f;
    integer total = 0, errors = 0;

    InstrMem #(.WORDS(16), .ADDR_BITS(4)) dut(.addr(addr), .instr(instr));
    // second instance loads 06_memory_system/tb/test_prog.hex (run from the repo root)
    InstrMem #(.WORDS(16), .ADDR_BITS(4), .INIT_FILE("06_memory_system/tb/test_prog.hex")) dut_f(.addr(addr), .instr(instr_f));

    // use_file = 0: check the hand-loaded instance, 1: check the $readmemh instance
    task check;
        input        use_file;
        input [31:0] a;
        input [31:0] expected;
        reg   [31:0] got;
    begin
        addr = a; #1;
        got = use_file ? instr_f : instr;
        total = total + 1;
        if (got === expected) $display("PASS: file=%0d addr=%h instr=%h", use_file, a, got);
        else begin
            errors = errors + 1;
            $display("FAIL: file=%0d addr=%h got=%h expected=%h", use_file, a, got, expected);
        end
    end
    endtask

    initial begin
        #1; // let the memory initial blocks finish first
        dut.mem[0]  = 32'h00a00093;
        dut.mem[1]  = 32'h01400113;
        dut.mem[2]  = 32'h002081b3;
        dut.mem[15] = 32'hdeadbeef;

        check(0, 32'h00, 32'h00a00093);
        check(0, 32'h04, 32'h01400113);
        check(0, 32'h08, 32'h002081b3);
        // unaligned low bits are ignored
        check(0, 32'h05, 32'h01400113);
        check(0, 32'h0b, 32'h002081b3);
        // unwritten word = NOP
        check(0, 32'h0c, 32'h00000013);
        // last word, then out of range = NOP
        check(0, 32'h3c, 32'hdeadbeef);
        check(0, 32'h40, 32'h00000013);
        check(0, 32'h80000000, 32'h00000013);

        // $readmemh instance
        check(1, 32'h00, 32'h00a00093);
        check(1, 32'h04, 32'h01400113);
        check(1, 32'h08, 32'h002081b3);
        check(1, 32'h0c, 32'h00000013);

        $display("");
        $display("========================================");
        $display("InstrMem Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
