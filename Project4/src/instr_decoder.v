// RV32I instruction field decoder.
//
// Splits a 32-bit instruction into its fields. This is pure wiring:
// every format uses the same bit positions for opcode, funct3, rs1,
// rs2, rd and funct7, but not every format uses every field.
// For example, in S/B-type the "rd" field holds immediate bits and in
// U/J-type the rs1/rs2/funct3/funct7 bits are immediate bits.
// The control unit decides which fields are meaningful.
//
//   31      25 24   20 19   15 14  12 11    7 6      0
//  +----------+-------+-------+------+-------+--------+
//  |  funct7  |  rs2  |  rs1  |funct3|  rd   | opcode |
//  +----------+-------+-------+------+-------+--------+
module InstrDecoder(
    input  wire [31:0] inst,
    output wire [6:0]  opcode,
    output wire [4:0]  rd,
    output wire [2:0]  funct3,
    output wire [4:0]  rs1,
    output wire [4:0]  rs2,
    output wire [6:0]  funct7
);

    assign opcode = inst[6:0];
    assign rd     = inst[11:7];
    assign funct3 = inst[14:12];
    assign rs1    = inst[19:15];
    assign rs2    = inst[24:20];
    assign funct7 = inst[31:25];

endmodule
