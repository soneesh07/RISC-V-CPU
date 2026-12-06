`timescale 1ns/1ps
// For every funct3 and a set of operand pairs, derive zero / alu_lsb the way
// the ALU would (SUB zero flag, SLT, SLTU) and compare branch_taken against
// the architectural definition of each branch.
module BranchCond_tb;

    reg        branch;
    reg  [2:0] funct3;
    reg        zero, alu_lsb;
    wire       branch_taken;

    integer total = 0, errors = 0;
    integer i, j, f;
    reg [31:0] vals [0:7];
    reg [31:0] a, b;
    reg        exp;

    BranchCond dut(.branch(branch), .funct3(funct3), .zero(zero),
                   .alu_lsb(alu_lsb), .branch_taken(branch_taken));

    task check;
        input         e;
        input [255:0] name;
    begin
        #1;
        total = total + 1;
        if (branch_taken === e) begin
            // only print the summary lines for the big sweep
        end else begin
            errors = errors + 1;
            $display("FAIL: %0s got=%b expected=%b (br=%b f3=%b zero=%b lsb=%b a=%h b=%h)",
                     name, branch_taken, e, branch, funct3, zero, alu_lsb, a, b);
        end
    end
    endtask

    initial begin
        vals[0] = 32'h00000000; vals[1] = 32'h00000001;
        vals[2] = 32'hffffffff; vals[3] = 32'h7fffffff;
        vals[4] = 32'h80000000; vals[5] = 32'h00000005;
        vals[6] = 32'hfffffffb; vals[7] = 32'h12345678;

        for (i = 0; i < 8; i = i + 1)
            for (j = 0; j < 8; j = j + 1) begin
                a = vals[i]; b = vals[j];
                for (f = 0; f < 8; f = f + 1) begin
                    funct3 = f[2:0];
                    branch = 1'b1;
                    // what the ALU would produce
                    case (f)
                        0, 1:    begin zero = ((a - b) == 32'd0); alu_lsb = 1'b0; end
                        4, 5:    begin zero = 1'b0; alu_lsb = ($signed(a) < $signed(b)); end
                        6, 7:    begin zero = 1'b0; alu_lsb = (a < b); end
                        default: begin zero = 1'b0; alu_lsb = 1'b0; end
                    endcase
                    case (f)
                        0:       exp = (a == b);
                        1:       exp = (a != b);
                        4:       exp = ($signed(a) <  $signed(b));
                        5:       exp = ($signed(a) >= $signed(b));
                        6:       exp = (a <  b);
                        7:       exp = (a >= b);
                        default: exp = 1'b0;
                    endcase
                    check(exp, "branch condition sweep");
                end
            end
        $display("sweep done: 8 x 8 operand pairs x 8 funct3 values");

        // branch = 0 forces not taken, whatever the flags are
        branch = 1'b0;
        for (f = 0; f < 8; f = f + 1) begin
            funct3 = f[2:0]; zero = 1'b1; alu_lsb = 1'b1;
            check(1'b0, "branch=0 never taken (zero=1 lsb=1)");
            zero = 1'b0; alu_lsb = 1'b0;
            check(1'b0, "branch=0 never taken (zero=0 lsb=0)");
        end

        $display("");
        $display("========================================");
        $display("BranchCond Test: %0d/%0d PASSED", total - errors, total);
        $display("========================================");
        if (errors != 0) $fatal(1, "%0d test(s) FAILED", errors);
        else $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
