// 32-bit adder (no carry-in). Same ports as before; now a thin wrapper
// around Add32c with cin tied to 0.
module Add32(
    input  wire [31:0] a,
    input  wire [31:0] b,
    output wire [31:0] sum,
    output wire        carry
);

    Add32c adder(
        .a(a),
        .b(b),
        .cin(1'b0),
        .sum(sum),
        .cout(carry)
    );

endmodule
