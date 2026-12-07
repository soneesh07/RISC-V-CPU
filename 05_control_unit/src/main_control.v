// RV32I main control: opcode -> datapath control signals.
//
// Signals that do not matter for an instruction ("don't care" in the
// design table) are driven to 0. Unknown opcodes behave as a NOP
// (every signal 0, so nothing is written and nothing branches).
//
// funct3 only matters for loads and stores (the access size):
//   loads : 000 LB, 001 LH, 010 LW, 100 LBU, 101 LHU
//   stores: 000 SB, 001 SH, 010 SW
// A load or store with any other funct3 (for example LD / LWU / SD, which are
// RV64 instructions) is not an RV32I instruction, so it is a NOP too.
//
//   alu_src_a : 00 = rs1, 01 = PC, 10 = constant 0
//   alu_src_b : 0 = rs2, 1 = immediate
//   imm_sel   : 000 none, 001 I, 010 S, 011 B, 100 U, 101 J (see ImmGen)
//   alu_op    : 00 = force ADD, 01 = branch, 10 = R-type, 11 = I-type
//   result_src: 00 = ALU result, 01 = memory data, 10 = PC + 4
module MainControl(
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    output reg        reg_write,
    output reg  [1:0] alu_src_a,
    output reg        alu_src_b,
    output reg  [2:0] imm_sel,
    output reg  [1:0] alu_op,
    output reg        mem_read,
    output reg        mem_write,
    output reg  [1:0] result_src,
    output reg        branch,
    output reg        jump,
    output reg        jalr
);

    localparam OP_R      = 7'b0110011;
    localparam OP_I_ALU  = 7'b0010011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;

    // Is this a legal access size for a load / for a store?
    wire load_ok  = (funct3 == 3'b000) || (funct3 == 3'b001) || (funct3 == 3'b010) ||
                    (funct3 == 3'b100) || (funct3 == 3'b101);
    wire store_ok = (funct3 == 3'b000) || (funct3 == 3'b001) || (funct3 == 3'b010);

    always @(*) begin
        // Defaults: NOP
        reg_write  = 1'b0;
        alu_src_a  = 2'b00;
        alu_src_b  = 1'b0;
        imm_sel    = 3'b000;
        alu_op     = 2'b00;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'b00;
        branch     = 1'b0;
        jump       = 1'b0;
        jalr       = 1'b0;

        case (opcode)
            OP_R: begin
                reg_write = 1'b1;
                alu_op    = 2'b10;
            end

            OP_I_ALU: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                imm_sel   = 3'b001;
                alu_op    = 2'b11;
            end

            OP_LOAD: begin
                if (load_ok) begin          // otherwise: NOP
                    reg_write  = 1'b1;
                    alu_src_b  = 1'b1;
                    imm_sel    = 3'b001;
                    mem_read   = 1'b1;
                    result_src = 2'b01;
                end
            end

            OP_STORE: begin
                if (store_ok) begin         // otherwise: NOP
                    alu_src_b = 1'b1;
                    imm_sel   = 3'b010;
                    mem_write = 1'b1;
                end
            end

            OP_BRANCH: begin
                imm_sel = 3'b011;
                alu_op  = 2'b01;
                branch  = 1'b1;
            end

            OP_JAL: begin
                reg_write  = 1'b1;
                imm_sel    = 3'b101;
                result_src = 2'b10;
                jump       = 1'b1;
            end

            OP_JALR: begin
                reg_write  = 1'b1;
                alu_src_b  = 1'b1;
                imm_sel    = 3'b001;
                result_src = 2'b10;
                jalr       = 1'b1;
            end

            OP_LUI: begin
                reg_write = 1'b1;
                alu_src_a = 2'b10;
                alu_src_b = 1'b1;
                imm_sel   = 3'b100;
            end

            OP_AUIPC: begin
                reg_write = 1'b1;
                alu_src_a = 2'b01;
                alu_src_b = 1'b1;
                imm_sel   = 3'b100;
            end

            default: begin
                // unknown opcode: NOP (defaults above)
            end
        endcase
    end

endmodule
