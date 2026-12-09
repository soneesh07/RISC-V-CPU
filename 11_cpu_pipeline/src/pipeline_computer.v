// The pipelined computer: the 5-stage pipelined RV32I CPU plus the same memory map as
// 10_computer_io (Rv32iComputer).
//
//                        +--> RAM (DataMem, 4 KB at 0x00000000)
//   Rv32iPipelineCpu --bus--> AddrDecoder --+
//   (EXT_BUS = 1)                            +--> I/O block (IoRegs at 0x10000000)
//                                            +--> anything else: unmapped (reads 0, writes ignored)
//
// AddrDecoder and IoRegs come from 10_computer_io/src and are used unchanged, so the
// address map and the register layout are the ones described there. Instruction memory is
// inside the CPU (separate from this bus, Harvard style).
//
// The ports and the internal names (cpu, ram, bus_*) are the same as in Rv32iComputer, so a
// testbench for one works on the other. The difference is in time: a load or store reaches
// the bus when it is in the MEM stage, and the dbg_pc output is the address being fetched
// (it does not stop on the final 'j done' loop, it cycles through done, done + 4, done + 8).
module Rv32iPipelineComputer #(
    parameter PROGRAM = ""
)(
    input  wire        clk,
    input  wire        rst,

    input  wire [31:0] switches,
    output wire [31:0] led_out,
    output wire        led_we,
    output wire        console_we,
    output wire [7:0]  console_data,

    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_instr,
    output wire        dbg_reg_write,
    output wire [4:0]  dbg_rd,
    output wire [31:0] dbg_wb
);

    wire [31:0] bus_addr, bus_wdata, bus_rdata;
    wire [2:0]  bus_funct3;
    wire        bus_read, bus_write;

    Rv32iPipelineCpu #(.PROGRAM(PROGRAM), .EXT_BUS(1)) cpu(
        .clk(clk), .rst(rst),
        .dbg_pc(dbg_pc), .dbg_instr(dbg_instr), .dbg_reg_write(dbg_reg_write),
        .dbg_rd(dbg_rd), .dbg_wb(dbg_wb),
        .bus_addr(bus_addr), .bus_wdata(bus_wdata), .bus_funct3(bus_funct3),
        .bus_read(bus_read), .bus_write(bus_write), .bus_rdata(bus_rdata)
    );

    wire sel_ram, sel_io;
    AddrDecoder dec(.addr(bus_addr), .sel_ram(sel_ram), .sel_io(sel_io));

    wire [31:0] ram_rdata, io_rdata;

    DataMem ram(.clk(clk), .mem_read(bus_read & sel_ram), .mem_write(bus_write & sel_ram),
                .funct3(bus_funct3), .addr(bus_addr), .write_data(bus_wdata),
                .read_data(ram_rdata));

    IoRegs io(.clk(clk), .rst(rst), .sel(sel_io), .mem_read(bus_read), .mem_write(bus_write),
              .funct3(bus_funct3), .addr(bus_addr), .write_data(bus_wdata),
              .read_data(io_rdata), .switches(switches), .led_out(led_out),
              .led_we(led_we), .console_we(console_we), .console_data(console_data));

    // read data: RAM, I/O, or 0 for an unmapped address
    assign bus_rdata = sel_ram ? ram_rdata :
                       sel_io  ? io_rdata  : 32'h00000000;

endmodule
