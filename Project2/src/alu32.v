// RV32I ALU
//
// alu_ctrl  operation
//   0000    ADD
//   0001    SUB   (a - b, uses the same adder: a + ~b + 1)
//   0010    AND
//   0011    OR
//   0100    XOR
//   0101    SLL
//   0110    SRL
//   0111    SRA
//   1000    SLT   (signed)
//   1001    SLTU  (unsigned)
//
// zero = 1 when out == 0  (used by BEQ/BNE: run SUB and look at zero;
//                          BLT/BGE/BLTU/BGEU: run SLT/SLTU and look at out[0])
module Alu32(
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_ctrl,
    output reg  [31:0] out,
    output wire        zero
);

    wire [31:0] w_add, w_and, w_or, w_xor, w_sll, w_srl, w_sra, w_slt, w_sltu;
    wire [31:0] b_adder;

    // SUB when alu_ctrl == 0001: invert b and set carry-in = 1
    wire sub = (alu_ctrl == 4'b0001);

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : binv_inst
            Xor xor_b(
                .a(b[i]),
                .b(sub),
                .out(b_adder[i])
            );
        end
    endgenerate

    // One adder serves both ADD and SUB
    Add32c adder(
        .a(a),
        .b(b_adder),
        .cin(sub),
        .sum(w_add),
        .cout()
    );

    And16 and1(.a(a[15:0]),  .b(b[15:0]),  .out(w_and[15:0]));
    And16 and2(.a(a[31:16]), .b(b[31:16]), .out(w_and[31:16]));

    Or16 or1(.a(a[15:0]),  .b(b[15:0]),  .out(w_or[15:0]));
    Or16 or2(.a(a[31:16]), .b(b[31:16]), .out(w_or[31:16]));

    generate
        for (i = 0; i < 32; i = i + 1) begin : xor_inst
            Xor xor_a(
                .a(a[i]),
                .b(b[i]),
                .out(w_xor[i])
            );
        end
    endgenerate

    assign w_sll  = a << b[4:0];
    assign w_srl  = a >> b[4:0];
    assign w_sra  = $signed(a) >>> b[4:0];
    assign w_slt  = ($signed(a) < $signed(b)) ? 32'b1 : 32'b0;
    assign w_sltu = (a < b) ? 32'b1 : 32'b0;

    always @(*) begin
        case (alu_ctrl)
            4'b0000: out = w_add;
            4'b0001: out = w_add;
            4'b0010: out = w_and;
            4'b0011: out = w_or;
            4'b0100: out = w_xor;
            4'b0101: out = w_sll;
            4'b0110: out = w_srl;
            4'b0111: out = w_sra;
            4'b1000: out = w_slt;
            4'b1001: out = w_sltu;
            default: out = 32'b0;
        endcase
    end

    assign zero = (out == 32'b0);

endmodule
