// Part 14 Step 3: load-use hazard detection (combinational)
// stall = the instruction in EX is a load whose rd is a source register of the
// instruction in ID. The load data only exists after MEM, so ID waits one cycle;
// forwarding (MEM/WB -> EX) then supplies the value.
// Only registers the ID instruction really reads count: LUI, AUIPC and JAL have no
// rs1/rs2 (those bits are immediate bits), and only R, S and B types read rs2.
module HazardUnit (
    input  wire       id_ex_mem_read,
    input  wire [4:0] id_ex_rd,
    input  wire [6:0] id_opcode,
    input  wire [4:0] id_rs1,
    input  wire [4:0] id_rs2,
    output wire       stall
);
    wire uses_rs1 = (id_opcode != 7'b0110111) &&    // LUI
                    (id_opcode != 7'b0010111) &&    // AUIPC
                    (id_opcode != 7'b1101111);      // JAL
    wire uses_rs2 = (id_opcode == 7'b0110011) ||    // R type
                    (id_opcode == 7'b0100011) ||    // stores
                    (id_opcode == 7'b1100011);      // branches

    assign stall = id_ex_mem_read && (id_ex_rd != 5'd0) &&
                   ((uses_rs1 && id_ex_rd == id_rs1) ||
                    (uses_rs2 && id_ex_rd == id_rs2));
endmodule
