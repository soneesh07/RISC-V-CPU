// RV32I next-PC selection.
//   normal          : PC + 4
//   branch taken    : PC + imm   (imm = B-type immediate, separate adder)
//   JAL             : PC + imm   (imm = J-type immediate, same adder)
//   JALR            : alu_out & ~1  (ALU computes rs1 + imm_I)
// pc_plus4 is also an output: it is the value JAL/JALR write to rd.
module NextPc(
    input  wire [31:0] pc,
    input  wire [31:0] imm,           // B or J immediate (from ImmGen)
    input  wire [31:0] alu_out,       // rs1 + imm_I for JALR
    input  wire        branch_taken,  // from BranchCond
    input  wire        jump,          // JAL
    input  wire        jalr,          // JALR
    output wire [31:0] pc_plus4,
    output wire [31:0] next_pc
);

    wire [31:0] pc_target = pc + imm;

    assign pc_plus4 = pc + 32'd4;

    assign next_pc = jalr                  ? (alu_out & 32'hFFFFFFFE) :
                     (jump | branch_taken) ? pc_target :
                                             pc_plus4;

endmodule
