// RV32I single-cycle CPU.
//
//   PC -> InstrMem -> InstrDecoder / ImmGen / ControlUnit
//      -> Regfile -> ALU -> (DataMem) -> write-back -> Regfile
//   BranchCond + NextPc compute the next PC.
//
// Reuses: PC (03_registers_memory), Regfile (03_registers_memory), Alu32 (02_alu), InstrDecoder and
// ImmGen (04_decoder_immgen), ControlUnit (05_control_unit), InstrMem / DataMem (06_memory_system),
// BranchCond / NextPc (07_branch_nextpc).
//
// The dbg_* outputs expose what is being committed this cycle (for testbenches).
//
// Data memory: by default (EXT_BUS = 0) the CPU uses its own DataMem and behaves as
// before. With EXT_BUS = 1 the data accesses go out on the bus_* ports instead and
// bus_rdata comes back from outside (10_computer_io: memory map, RAM and I/O); the
// internal DataMem is then switched off. The bus_* outputs are always driven.
module Rv32iCpu #(
    parameter PROGRAM = "",         // optional $readmemh file for instruction memory
    parameter EXT_BUS = 0           // 1 = data accesses use the bus_* ports
)(
    input  wire        clk,
    input  wire        rst,

    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_instr,
    output wire        dbg_reg_write,
    output wire [4:0]  dbg_rd,
    output wire [31:0] dbg_wb,

    // data bus (used when EXT_BUS = 1)
    output wire [31:0] bus_addr,
    output wire [31:0] bus_wdata,
    output wire [2:0]  bus_funct3,
    output wire        bus_read,
    output wire        bus_write,
    input  wire [31:0] bus_rdata
);

    // ---------------- fetch ----------------
    wire [31:0] pc, next_pc, pc_plus4, instr;

    // PC is loaded with next_pc every cycle (ld = 1, inc = 0); rst forces it to 0
    PC pc_reg(.in(next_pc), .ld(1'b1), .inc(1'b0), .rst(rst), .clk(clk), .out(pc));

    InstrMem #(.INIT_FILE(PROGRAM)) imem(.addr(pc), .instr(instr));

    // ---------------- decode ----------------
    wire [6:0] opcode, funct7;
    wire [4:0] rd, rs1, rs2;
    wire [2:0] funct3;

    InstrDecoder dec(.inst(instr), .opcode(opcode), .rd(rd), .funct3(funct3),
                     .rs1(rs1), .rs2(rs2), .funct7(funct7));

    wire        reg_write_raw, alu_src_b, mem_read, mem_write_raw, branch, jump, jalr;
    wire [1:0]  alu_src_a, result_src;
    wire [2:0]  imm_sel;
    wire [3:0]  alu_ctrl;

    ControlUnit ctrl(.opcode(opcode), .funct3(funct3), .funct7(funct7),
                     .reg_write(reg_write_raw), .alu_src_a(alu_src_a), .alu_src_b(alu_src_b),
                     .imm_sel(imm_sel), .alu_ctrl(alu_ctrl), .mem_read(mem_read),
                     .mem_write(mem_write_raw), .result_src(result_src),
                     .branch(branch), .jump(jump), .jalr(jalr));

    // While rst is high nothing may be committed: both write enables are forced low.
    // (rst only forces the PC to 0, so without this the instruction at address 0
    // would still write a register or memory during a reset in the middle of a run.)
    wire reg_write = reg_write_raw & ~rst;
    wire mem_write = mem_write_raw & ~rst;

    wire [31:0] imm;
    ImmGen immgen(.inst(instr), .imm_sel(imm_sel), .imm(imm));

    // ---------------- register file ----------------
    wire [31:0] rs1_data, rs2_data, wb_data;

    Regfile rf(.clk(clk), .reg_write(reg_write), .rs1(rs1), .rs2(rs2), .rd(rd),
               .write_data(wb_data), .read_data1(rs1_data), .read_data2(rs2_data));

    // ---------------- execute ----------------
    // alu_src_a: 00 rs1, 01 PC, 10 constant 0     alu_src_b: 0 rs2, 1 immediate
    wire [31:0] alu_a = (alu_src_a == 2'b01) ? pc :
                        (alu_src_a == 2'b10) ? 32'h00000000 : rs1_data;
    wire [31:0] alu_b = alu_src_b ? imm : rs2_data;

    wire [31:0] alu_out;
    wire        zero;

    Alu32 alu(.a(alu_a), .b(alu_b), .alu_ctrl(alu_ctrl), .out(alu_out), .zero(zero));

    // ---------------- memory ----------------
    // funct3 (from the instruction) selects the size: LB/LH/LW/LBU/LHU, SB/SH/SW
    wire [31:0] mem_rdata, dmem_rdata;

    // EXT_BUS is a 32-bit parameter; this 1-bit flag keeps the expressions below 1 bit wide
    localparam USE_BUS = (EXT_BUS != 0);

    // the internal memory is switched off when the data bus is external
    DataMem dmem(.clk(clk), .mem_read(mem_read & ~USE_BUS), .mem_write(mem_write & ~USE_BUS),
                 .funct3(funct3), .addr(alu_out), .write_data(rs2_data), .read_data(dmem_rdata));

    assign bus_addr   = alu_out;
    assign bus_wdata  = rs2_data;
    assign bus_funct3 = funct3;
    assign bus_read   = mem_read;
    assign bus_write  = mem_write;

    assign mem_rdata = USE_BUS ? bus_rdata : dmem_rdata;

    // ---------------- write-back: 00 ALU, 01 memory, 10 PC + 4 ----------------
    assign wb_data = (result_src == 2'b01) ? mem_rdata :
                     (result_src == 2'b10) ? pc_plus4  : alu_out;

    // ---------------- next PC ----------------
    wire branch_taken;

    BranchCond bcond(.branch(branch), .funct3(funct3), .zero(zero),
                     .alu_lsb(alu_out[0]), .branch_taken(branch_taken));

    NextPc npc(.pc(pc), .imm(imm), .alu_out(alu_out), .branch_taken(branch_taken),
               .jump(jump), .jalr(jalr), .pc_plus4(pc_plus4), .next_pc(next_pc));

    // ---------------- debug ----------------
    assign dbg_pc        = pc;
    assign dbg_instr     = instr;
    assign dbg_reg_write = reg_write;
    assign dbg_rd        = rd;
    assign dbg_wb        = wb_data;

endmodule
