// RV32I ALU control: (alu_op, funct3, funct7) -> 4-bit ALU operation.
//
// alu_ctrl encoding (matches Alu32 in Project2):
//   0000 ADD   0001 SUB   0010 AND   0011 OR    0100 XOR
//   0101 SLL   0110 SRL   0111 SRA   1000 SLT   1001 SLTU
//
// alu_op:
//   00  force ADD (loads, stores, JALR, LUI, AUIPC, JAL)
//   01  branch: BEQ/BNE -> SUB, BLT/BGE -> SLT, BLTU/BGEU -> SLTU
//   10  R-type: funct3, and funct7[5] to separate ADD/SUB and SRL/SRA
//   11  I-type ALU: funct3 only; funct7[5] is used ONLY to separate
//       SRLI from SRAI. For ADDI and the other immediate ops, inst[30] is
//       part of the immediate, so it must never select SUB.
module AluControl(
    input  wire [1:0] alu_op,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    output reg  [3:0] alu_ctrl
);

    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SUB  = 4'b0001;
    localparam ALU_AND  = 4'b0010;
    localparam ALU_OR   = 4'b0011;
    localparam ALU_XOR  = 4'b0100;
    localparam ALU_SLL  = 4'b0101;
    localparam ALU_SRL  = 4'b0110;
    localparam ALU_SRA  = 4'b0111;
    localparam ALU_SLT  = 4'b1000;
    localparam ALU_SLTU = 4'b1001;

    wire f7_5 = funct7[5];   // inst[30]

    always @(*) begin
        case (alu_op)
            2'b00: alu_ctrl = ALU_ADD;

            2'b01: begin
                case (funct3)
                    3'b000, 3'b001: alu_ctrl = ALU_SUB;    // BEQ, BNE
                    3'b100, 3'b101: alu_ctrl = ALU_SLT;    // BLT, BGE
                    3'b110, 3'b111: alu_ctrl = ALU_SLTU;   // BLTU, BGEU
                    default:        alu_ctrl = ALU_ADD;    // invalid branch
                endcase
            end

            2'b10: begin
                case (funct3)
                    3'b000:  alu_ctrl = f7_5 ? ALU_SUB : ALU_ADD;
                    3'b001:  alu_ctrl = ALU_SLL;
                    3'b010:  alu_ctrl = ALU_SLT;
                    3'b011:  alu_ctrl = ALU_SLTU;
                    3'b100:  alu_ctrl = ALU_XOR;
                    3'b101:  alu_ctrl = f7_5 ? ALU_SRA : ALU_SRL;
                    3'b110:  alu_ctrl = ALU_OR;
                    default: alu_ctrl = ALU_AND;           // 3'b111
                endcase
            end

            default: begin   // 2'b11: I-type ALU
                case (funct3)
                    3'b000:  alu_ctrl = ALU_ADD;           // ADDI (never SUB)
                    3'b001:  alu_ctrl = ALU_SLL;           // SLLI
                    3'b010:  alu_ctrl = ALU_SLT;           // SLTI
                    3'b011:  alu_ctrl = ALU_SLTU;          // SLTIU
                    3'b100:  alu_ctrl = ALU_XOR;           // XORI
                    3'b101:  alu_ctrl = f7_5 ? ALU_SRA : ALU_SRL;  // SRAI / SRLI
                    3'b110:  alu_ctrl = ALU_OR;            // ORI
                    default: alu_ctrl = ALU_AND;           // ANDI
                endcase
            end
        endcase
    end

endmodule
