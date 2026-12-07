// Memory map decoder for the data bus.
//
//   0x00000000 - 0x00000FFF   RAM        (4 KB)        sel_ram
//   0x10000000 - 0x1000000F   I/O block  (16 bytes)    sel_io
//   everything else           unmapped: reads 0, writes are ignored
//
// Only the address decides; sel_ram and sel_io are never 1 at the same time.
// The instruction memory is not on this bus (the CPU fetches from it directly).
module AddrDecoder (
    input  wire [31:0] addr,
    output wire        sel_ram,
    output wire        sel_io
);
    assign sel_ram = (addr[31:12] == 20'h00000);      // 0x0000_0000 .. 0x0000_0FFF
    assign sel_io  = (addr[31:4]  == 28'h1000000);    // 0x1000_0000 .. 0x1000_000F
endmodule
