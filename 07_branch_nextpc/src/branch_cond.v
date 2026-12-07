// RV32I branch condition: decides whether a conditional branch is taken.
// The ALU compares rs1 and rs2 (see AluControl):
//   BEQ/BNE   : ALU does SUB,  use zero
//   BLT/BGE   : ALU does SLT,  use alu_out[0]
//   BLTU/BGEU : ALU does SLTU, use alu_out[0]
// branch_taken is 0 when branch = 0 or funct3 is invalid (010, 011).
module BranchCond(
    input  wire       branch,       // instruction is a conditional branch
    input  wire [2:0] funct3,
    input  wire       zero,         // ALU result == 0
    input  wire       alu_lsb,      // alu_out[0] (SLT/SLTU result)
    output reg        branch_taken
);

    always @(*) begin
        branch_taken = 1'b0;
        if (branch) begin
            case (funct3)
                3'b000:  branch_taken = zero;       // BEQ
                3'b001:  branch_taken = ~zero;      // BNE
                3'b100:  branch_taken = alu_lsb;    // BLT
                3'b101:  branch_taken = ~alu_lsb;   // BGE
                3'b110:  branch_taken = alu_lsb;    // BLTU
                3'b111:  branch_taken = ~alu_lsb;   // BGEU
                default: branch_taken = 1'b0;
            endcase
        end
    end

endmodule
