// A small complete computer: the RV32I CPU plus a memory map.
//
//                +--> RAM (DataMem, 4 KB at 0x00000000)
//   Rv32iCpu --bus--> AddrDecoder --+
//   (EXT_BUS = 1)                    +--> I/O block (IoRegs at 0x10000000)
//                                    +--> anything else: unmapped (reads 0, writes ignored)
//
// Instruction memory is inside the CPU (separate from this bus, Harvard style).
// See AddrDecoder and IoRegs for the address map and the register layout.
module Rv32iComputer #(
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

    Rv32iCpu #(.PROGRAM(PROGRAM), .EXT_BUS(1)) cpu(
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
