// RV32I 5-stage pipelined CPU (optional Part 14).  IF -> ID -> EX -> MEM -> WB
//
// STEPS 1-3: pipeline registers, forwarding (EX/MEM and MEM/WB into EX, WB to ID) and
// load-use stalling (HazardUnit: 1 bubble when the instruction in ID needs a value that
// the load in EX has not read from memory yet).
//   - no flush on a taken branch or jump (Step 4): the redirect works, but the two
//     instructions fetched behind it still run.
// The `flush` wire below is tied to 0 until Step 4. A stall can never coincide with a
// redirect (a stall needs a load in EX, a redirect needs a branch/jump in EX); when
// Step 4 adds flushing, flush wins over stall anyway.
//
// Reuses the single-cycle building blocks unchanged: PC, InstrMem, InstrDecoder, ImmGen,
// ControlUnit, Regfile, Alu32, BranchCond, NextPc, DataMem.
//
// Stage / register layout
//   IF   : PC, InstrMem
//   IF/ID  : pc, instr
//   ID   : InstrDecoder, ControlUnit, ImmGen, Regfile read
//   ID/EX  : pc, rs1_data, rs2_data, imm, rs1, rs2, rd, funct3, all control signals
//   EX   : ALU, BranchCond, NextPc (branch / jump resolved here)
//   EX/MEM : alu_out, rs2_data (store data), rd, funct3, pc_plus4, MEM + WB controls
//   MEM  : DataMem
//   MEM/WB : alu_out, mem_rdata, pc_plus4, rd, WB controls
//   WB   : result select, Regfile write
//
// rst: PC goes to 0 and every pipeline register becomes a bubble (all control
// signals 0, instruction = nop). reg_write and mem_write are also gated with ~rst,
// as in the single-cycle CPU, so nothing is committed while rst is high.
//
// The dbg_pc / dbg_instr outputs show the instruction being FETCHED; dbg_reg_write,
// dbg_rd and dbg_wb show the register write being committed in WB this cycle.
// Data memory is the internal DataMem only (no external bus yet).
module Rv32iPipelineCpu #(
    parameter PROGRAM = ""          // hex file loaded into instruction memory
)(
    input  wire        clk,
    input  wire        rst,

    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_instr,
    output wire        dbg_reg_write,
    output wire [4:0]  dbg_rd,
    output wire [31:0] dbg_wb
);

    localparam [31:0] NOP = 32'h00000013;       // addi x0, x0, 0

    // Hazard control.
    wire stall;                 // Step 3: hold PC and IF/ID, bubble into ID/EX
    wire flush = 1'b0;          // Step 4: bubble into IF/ID and ID/EX

    // ======================= IF =======================
    wire [31:0] pc, if_instr, next_pc, redirect_pc;
    wire        redirect;                       // EX: taken branch or jump

    wire [31:0] pc_plus4_if = pc + 32'd4;
    assign next_pc = redirect ? redirect_pc : pc_plus4_if;

    // PC is loaded with next_pc every cycle unless stalled; rst forces it to 0
    PC pc_reg(.in(next_pc), .ld(~stall), .inc(1'b0), .rst(rst), .clk(clk), .out(pc));

    InstrMem #(.INIT_FILE(PROGRAM)) imem(.addr(pc), .instr(if_instr));

    // ------------------- IF/ID -------------------
    reg [31:0] if_id_pc, if_id_instr;

    always @(posedge clk) begin
        if (rst || flush) begin
            if_id_pc    <= 32'h00000000;
            if_id_instr <= NOP;
        end else if (!stall) begin
            if_id_pc    <= pc;
            if_id_instr <= if_instr;
        end
    end

    // ======================= ID =======================
    wire [6:0] opcode, funct7;
    wire [4:0] rd, rs1, rs2;
    wire [2:0] funct3;

    InstrDecoder dec(.inst(if_id_instr), .opcode(opcode), .rd(rd), .funct3(funct3),
                     .rs1(rs1), .rs2(rs2), .funct7(funct7));

    // ID/EX fields used by the hazard unit (declared here, written in the ID/EX block)
    reg  [4:0]  id_ex_rd;
    reg         id_ex_mem_read;

    HazardUnit haz(.id_ex_mem_read(id_ex_mem_read), .id_ex_rd(id_ex_rd),
                   .id_opcode(opcode), .id_rs1(rs1), .id_rs2(rs2), .stall(stall));

    wire        id_reg_write, id_alu_src_b, id_mem_read, id_mem_write;
    wire        id_branch, id_jump, id_jalr;
    wire [1:0]  id_alu_src_a, id_result_src;
    wire [2:0]  id_imm_sel;
    wire [3:0]  id_alu_ctrl;

    ControlUnit ctrl(.opcode(opcode), .funct3(funct3), .funct7(funct7),
                     .reg_write(id_reg_write), .alu_src_a(id_alu_src_a),
                     .alu_src_b(id_alu_src_b), .imm_sel(id_imm_sel),
                     .alu_ctrl(id_alu_ctrl), .mem_read(id_mem_read),
                     .mem_write(id_mem_write), .result_src(id_result_src),
                     .branch(id_branch), .jump(id_jump), .jalr(id_jalr));

    wire [31:0] id_imm;
    ImmGen immgen(.inst(if_id_instr), .imm_sel(id_imm_sel), .imm(id_imm));

    // register file: read here (ID), written from WB
    wire [31:0] id_rs1_data, id_rs2_data, wb_data;
    wire [4:0]  wb_rd;
    wire        wb_reg_write;

    Regfile rf(.clk(clk), .reg_write(wb_reg_write), .rs1(rs1), .rs2(rs2), .rd(wb_rd),
               .write_data(wb_data), .read_data1(id_rs1_data), .read_data2(id_rs2_data));

    // WB -> ID bypass: the register file is only updated at the clock edge
    wire [31:0] id_rs1_value = (wb_reg_write && wb_rd != 5'd0 && wb_rd == rs1) ? wb_data : id_rs1_data;
    wire [31:0] id_rs2_value = (wb_reg_write && wb_rd != 5'd0 && wb_rd == rs2) ? wb_data : id_rs2_data;

    // ------------------- ID/EX -------------------
    reg [31:0] id_ex_pc, id_ex_rs1_data, id_ex_rs2_data, id_ex_imm;
    reg [4:0]  id_ex_rs1, id_ex_rs2;
    reg [2:0]  id_ex_funct3;
    reg        id_ex_reg_write, id_ex_alu_src_b, id_ex_mem_write;
    reg        id_ex_branch, id_ex_jump, id_ex_jalr;
    reg [1:0]  id_ex_alu_src_a, id_ex_result_src;
    reg [3:0]  id_ex_alu_ctrl;

    wire id_ex_bubble = rst | flush | stall;

    always @(posedge clk) begin
        if (id_ex_bubble) begin
            id_ex_pc         <= 32'h00000000;
            id_ex_rs1_data   <= 32'h00000000;
            id_ex_rs2_data   <= 32'h00000000;
            id_ex_imm        <= 32'h00000000;
            id_ex_rs1        <= 5'd0;
            id_ex_rs2        <= 5'd0;
            id_ex_rd         <= 5'd0;
            id_ex_funct3     <= 3'd0;
            id_ex_reg_write  <= 1'b0;
            id_ex_alu_src_a  <= 2'b00;
            id_ex_alu_src_b  <= 1'b0;
            id_ex_alu_ctrl   <= 4'd0;
            id_ex_mem_read   <= 1'b0;
            id_ex_mem_write  <= 1'b0;
            id_ex_result_src <= 2'b00;
            id_ex_branch     <= 1'b0;
            id_ex_jump       <= 1'b0;
            id_ex_jalr       <= 1'b0;
        end else begin
            id_ex_pc         <= if_id_pc;
            id_ex_rs1_data   <= id_rs1_value;
            id_ex_rs2_data   <= id_rs2_value;
            id_ex_imm        <= id_imm;
            id_ex_rs1        <= rs1;
            id_ex_rs2        <= rs2;
            id_ex_rd         <= rd;
            id_ex_funct3     <= funct3;
            id_ex_reg_write  <= id_reg_write;
            id_ex_alu_src_a  <= id_alu_src_a;
            id_ex_alu_src_b  <= id_alu_src_b;
            id_ex_alu_ctrl   <= id_alu_ctrl;
            id_ex_mem_read   <= id_mem_read;
            id_ex_mem_write  <= id_mem_write;
            id_ex_result_src <= id_result_src;
            id_ex_branch     <= id_branch;
            id_ex_jump       <= id_jump;
            id_ex_jalr       <= id_jalr;
        end
    end

    // ======================= EX =======================
    // forwarding: 10 = from EX/MEM, 01 = from MEM/WB, 00 = ID/EX value
    reg [31:0] ex_mem_alu_out, ex_mem_rs2_data, ex_mem_pc_plus4;
    reg [4:0]  ex_mem_rd;
    reg        ex_mem_reg_write;
    reg [1:0]  ex_mem_result_src;
    reg [4:0]  mem_wb_rd;
    reg        mem_wb_reg_write;
    wire [1:0] forward_a, forward_b;

    ForwardingUnit fwd(.id_ex_rs1(id_ex_rs1), .id_ex_rs2(id_ex_rs2),
                       .ex_mem_rd(ex_mem_rd), .ex_mem_reg_write(ex_mem_reg_write),
                       .mem_wb_rd(mem_wb_rd), .mem_wb_reg_write(mem_wb_reg_write),
                       .forward_a(forward_a), .forward_b(forward_b));

    // JAL / JALR write PC + 4, not the ALU result
    wire [31:0] ex_mem_value = (ex_mem_result_src == 2'b10) ? ex_mem_pc_plus4 : ex_mem_alu_out;

    wire [31:0] ex_rs1 = (forward_a == 2'b10) ? ex_mem_value :
                         (forward_a == 2'b01) ? wb_data : id_ex_rs1_data;
    wire [31:0] ex_rs2 = (forward_b == 2'b10) ? ex_mem_value :
                         (forward_b == 2'b01) ? wb_data : id_ex_rs2_data;

    // alu_src_a: 00 rs1, 01 PC, 10 constant 0      alu_src_b: 0 rs2, 1 immediate
    wire [31:0] ex_alu_a = (id_ex_alu_src_a == 2'b01) ? id_ex_pc :
                           (id_ex_alu_src_a == 2'b10) ? 32'h00000000 : ex_rs1;
    wire [31:0] ex_alu_b = id_ex_alu_src_b ? id_ex_imm : ex_rs2;

    wire [31:0] ex_alu_out;
    wire        ex_zero;

    Alu32 alu(.a(ex_alu_a), .b(ex_alu_b), .alu_ctrl(id_ex_alu_ctrl),
              .out(ex_alu_out), .zero(ex_zero));

    wire        ex_branch_taken;
    wire [31:0] ex_pc_plus4, ex_next_pc;

    BranchCond bcond(.branch(id_ex_branch), .funct3(id_ex_funct3), .zero(ex_zero),
                     .alu_lsb(ex_alu_out[0]), .branch_taken(ex_branch_taken));

    NextPc npc(.pc(id_ex_pc), .imm(id_ex_imm), .alu_out(ex_alu_out),
               .branch_taken(ex_branch_taken), .jump(id_ex_jump), .jalr(id_ex_jalr),
               .pc_plus4(ex_pc_plus4), .next_pc(ex_next_pc));

    assign redirect    = ex_branch_taken | id_ex_jump | id_ex_jalr;
    assign redirect_pc = ex_next_pc;

    // ------------------- EX/MEM -------------------
    reg [2:0]  ex_mem_funct3;
    reg        ex_mem_mem_read, ex_mem_mem_write;

    always @(posedge clk) begin
        if (rst) begin
            ex_mem_alu_out    <= 32'h00000000;
            ex_mem_rs2_data   <= 32'h00000000;
            ex_mem_pc_plus4   <= 32'h00000000;
            ex_mem_rd         <= 5'd0;
            ex_mem_funct3     <= 3'd0;
            ex_mem_reg_write  <= 1'b0;
            ex_mem_mem_read   <= 1'b0;
            ex_mem_mem_write  <= 1'b0;
            ex_mem_result_src <= 2'b00;
        end else begin
            ex_mem_alu_out    <= ex_alu_out;
            ex_mem_rs2_data   <= ex_rs2;
            ex_mem_pc_plus4   <= ex_pc_plus4;
            ex_mem_rd         <= id_ex_rd;
            ex_mem_funct3     <= id_ex_funct3;
            ex_mem_reg_write  <= id_ex_reg_write;
            ex_mem_mem_read   <= id_ex_mem_read;
            ex_mem_mem_write  <= id_ex_mem_write;
            ex_mem_result_src <= id_ex_result_src;
        end
    end

    // ======================= MEM =======================
    // funct3 (carried from the instruction) selects the size: LB/LH/LW/LBU/LHU, SB/SH/SW
    wire [31:0] mem_rdata;

    DataMem dmem(.clk(clk), .mem_read(ex_mem_mem_read),
                 .mem_write(ex_mem_mem_write & ~rst),
                 .funct3(ex_mem_funct3), .addr(ex_mem_alu_out),
                 .write_data(ex_mem_rs2_data), .read_data(mem_rdata));

    // ------------------- MEM/WB -------------------
    reg [31:0] mem_wb_alu_out, mem_wb_mem_rdata, mem_wb_pc_plus4;
    reg [1:0]  mem_wb_result_src;

    always @(posedge clk) begin
        if (rst) begin
            mem_wb_alu_out    <= 32'h00000000;
            mem_wb_mem_rdata  <= 32'h00000000;
            mem_wb_pc_plus4   <= 32'h00000000;
            mem_wb_rd         <= 5'd0;
            mem_wb_reg_write  <= 1'b0;
            mem_wb_result_src <= 2'b00;
        end else begin
            mem_wb_alu_out    <= ex_mem_alu_out;
            mem_wb_mem_rdata  <= mem_rdata;
            mem_wb_pc_plus4   <= ex_mem_pc_plus4;
            mem_wb_rd         <= ex_mem_rd;
            mem_wb_reg_write  <= ex_mem_reg_write;
            mem_wb_result_src <= ex_mem_result_src;
        end
    end

    // ======================= WB =======================
    // result_src: 00 ALU, 01 memory, 10 PC + 4
    assign wb_data = (mem_wb_result_src == 2'b01) ? mem_wb_mem_rdata :
                     (mem_wb_result_src == 2'b10) ? mem_wb_pc_plus4  : mem_wb_alu_out;
    assign wb_rd        = mem_wb_rd;
    assign wb_reg_write = mem_wb_reg_write & ~rst;

    // ---------------- debug ----------------
    assign dbg_pc        = pc;
    assign dbg_instr     = if_instr;
    assign dbg_reg_write = wb_reg_write;
    assign dbg_rd        = wb_rd;
    assign dbg_wb        = wb_data;

endmodule
