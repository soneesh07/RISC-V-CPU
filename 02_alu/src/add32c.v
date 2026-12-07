// 32-bit ripple-carry adder with carry-in and carry-out.
// Built from 32 full adders so SUB can use the same adder (a + ~b + 1).
module Add32c(
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire        cin,
    output wire [31:0] sum,
    output wire        cout
);

    wire [32:0] c;
    assign c[0] = cin;

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : adder_inst
            Fulladder fa(
                .a(a[i]),
                .b(b[i]),
                .c(c[i]),
                .sum(sum[i]),
                .carry(c[i+1])
            );
        end
    endgenerate

    assign cout = c[32];

endmodule
