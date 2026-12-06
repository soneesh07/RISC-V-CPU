module ImmGen(
    input [31:0] inst,
    input [2:0] imm_sel,
    output [31:0] imm
);

    wire [31:0] w[5:0];
    // R-type
    assign w[0] = 32'b0;
    // I-type
    assign w[1] = {{20{inst[31]}},inst[31:20]};
    // S-type
    assign w[2] = {{20{inst[31]}}, inst[31:25], inst[11:7]};
    // B-type
    assign w[3] = {{19{inst[31]}}, inst[31], inst[7],inst[30:25], inst[11:8], 1'b0};
    // U-type
    assign w[4] = {inst[31:12], 12'b0};
    //J-type
    assign w[5] = {{11{inst[31]}},inst[31],inst[19:12],inst[20],inst[30:21], 1'b0};
    
    Mux8way32 mux1(
        .a(w[0]),
        .b(w[1]),
        .c(w[2]),
        .d(w[3]),
        .e(w[4]),
        .f(w[5]),
        .g(32'b0),
        .h(32'b0),
        .s(imm_sel),
        .out(imm)
    );

endmodule