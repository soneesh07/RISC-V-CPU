// RV32I data memory: byte-addressable, little-endian, 32-bit word access (LW/SW).
// Write is synchronous (posedge clk, when mem_write = 1).
// Read is combinational; read_data is 0 when mem_read = 0.
// addr[1:0] are ignored for now (word-aligned LW/SW only). Byte/halfword
// access (LB/LH/SB/SH) will be added later. Addresses wrap at DEPTH bytes.
module DataMem #(
    parameter DEPTH     = 4096,          // bytes
    parameter ADDR_BITS = 12             // log2(DEPTH)
)(
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);

    reg [7:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1) mem[i] = 8'h00;
    end

    wire [ADDR_BITS-1:0] base = {addr[ADDR_BITS-1:2], 2'b00};

    always @(posedge clk) begin
        if (mem_write) begin
            mem[base]     <= write_data[7:0];
            mem[base + 1] <= write_data[15:8];
            mem[base + 2] <= write_data[23:16];
            mem[base + 3] <= write_data[31:24];
        end
    end

    assign read_data = mem_read ? {mem[base + 3], mem[base + 2], mem[base + 1], mem[base]}
                                : 32'h00000000;

endmodule
