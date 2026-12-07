// RV32I data memory: byte-addressable, little-endian.
// Supports LB LH LW LBU LHU and SB SH SW; funct3 (straight from the instruction)
// picks the access size:
//   funct3 : 000 byte, 001 halfword, 010 word, 100 byte unsigned, 101 halfword unsigned
//   (stores use 000, 001, 010 only)
// Write is synchronous (posedge clk, when mem_write = 1): only the bytes that the
// store covers are changed, every other byte keeps its value.
// Read is combinational; read_data is 0 when mem_read = 0.
// Loads sign-extend (LB, LH) or zero-extend (LBU, LHU) to 32 bits.
// Only aligned accesses are supported. A misaligned halfword or word access uses
// the aligned address below it (addr[0] is ignored for halfwords, addr[1:0] for
// words). A funct3 that is not valid for the access reads 0 / writes nothing.
// Addresses wrap at DEPTH bytes.
module DataMem #(
    parameter DEPTH     = 4096,          // bytes
    parameter ADDR_BITS = 12             // log2(DEPTH)
)(
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,           // 000 B, 001 H, 010 W, 100 BU, 101 HU
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);

    reg [7:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1) mem[i] = 8'h00;
    end

    wire [ADDR_BITS-1:0] base = {addr[ADDR_BITS-1:2], 2'b00};   // start of the word
    wire [1:0]           off  = addr[1:0];                      // byte inside the word

    // ---------------- store: which bytes of the word to change ----------------
    // byte_en[k] = 1 means byte k of the word is written with lanes[8k+7:8k].
    // lanes holds the store data copied into every position it could land in,
    // so each byte simply takes the lane it sits in.
    reg [3:0]  byte_en;
    reg [31:0] lanes;

    always @(*) begin
        case (funct3)
            3'b000: begin                                       // SB
                byte_en = 4'b0001 << off;
                lanes   = {4{write_data[7:0]}};
            end
            3'b001: begin                                       // SH
                byte_en = off[1] ? 4'b1100 : 4'b0011;
                lanes   = {2{write_data[15:0]}};
            end
            3'b010: begin                                       // SW
                byte_en = 4'b1111;
                lanes   = write_data;
            end
            default: begin                                      // not a store size
                byte_en = 4'b0000;
                lanes   = write_data;
            end
        endcase
    end

    always @(posedge clk) begin
        if (mem_write) begin
            if (byte_en[0]) mem[base]     <= lanes[7:0];
            if (byte_en[1]) mem[base + 1] <= lanes[15:8];
            if (byte_en[2]) mem[base + 2] <= lanes[23:16];
            if (byte_en[3]) mem[base + 3] <= lanes[31:24];
        end
    end

    // ---------------- load: pick the bytes, then extend ----------------
    wire [31:0] word = {mem[base + 3], mem[base + 2], mem[base + 1], mem[base]};

    wire [7:0]  b = (off == 2'd0) ? word[7:0]   :
                    (off == 2'd1) ? word[15:8]  :
                    (off == 2'd2) ? word[23:16] : word[31:24];
    wire [15:0] h = off[1] ? word[31:16] : word[15:0];

    reg [31:0] load_data;

    always @(*) begin
        case (funct3)
            3'b000:  load_data = {{24{b[7]}}, b};      // LB  (sign extend)
            3'b001:  load_data = {{16{h[15]}}, h};     // LH  (sign extend)
            3'b010:  load_data = word;                 // LW
            3'b100:  load_data = {24'b0, b};           // LBU (zero extend)
            3'b101:  load_data = {16'b0, h};           // LHU (zero extend)
            default: load_data = 32'b0;
        endcase
    end

    assign read_data = mem_read ? load_data : 32'h00000000;

endmodule
