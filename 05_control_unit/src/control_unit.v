// RV32I control unit: instruction fields -> all control signals.
// Wraps MainControl and AluControl. Feed it opcode/funct3/funct7 from
// InstrDecoder (04_decoder_immgen). The 2-bit alu_op stays internal.
// funct3 goes to AluControl (ALU operation) and to MainControl (load/store size).
module ControlUnit(
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,

    output wire       reg_write,
    output wire [1:0] alu_src_a,
    output wire       alu_src_b,
    output wire [2:0] imm_sel,
    output wire [3:0] alu_ctrl,
    output wire       mem_read,
    output wire       mem_write,
    output wire [1:0] result_src,
    output wire       branch,
    output wire       jump,
    output wire       jalr
);

    wire [1:0] alu_op;

    MainControl main_ctrl(
        .opcode(opcode),
        .funct3(funct3),
        .reg_write(reg_write),
        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .imm_sel(imm_sel),
        .alu_op(alu_op),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .result_src(result_src),
        .branch(branch),
        .jump(jump),
        .jalr(jalr)
    );

    AluControl alu_ctrl_unit(
        .alu_op(alu_op),
        .funct3(funct3),
        .funct7(funct7),
        .alu_ctrl(alu_ctrl)
    );

endmodule
