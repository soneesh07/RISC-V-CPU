// RV32I instruction memory: read-only, word-organised, combinational read.
// addr is the byte address (PC). addr[1:0] are ignored (instructions are
// 4-byte aligned). Unloaded or out-of-range words read as NOP (addi x0,x0,0).
// Load a program with INIT_FILE (hex, one 32-bit word per line, $readmemh).
module InstrMem #(
    parameter WORDS     = 1024,          // 4 KB
    parameter ADDR_BITS = 10,            // log2(WORDS)
    parameter INIT_FILE = ""
)(
    input  wire [31:0] addr,
    output wire [31:0] instr
);

    localparam NOP = 32'h00000013;

    reg [31:0] mem [0:WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < WORDS; i = i + 1) mem[i] = NOP;
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    wire in_range = (addr[31:ADDR_BITS+2] == 0);
    assign instr = in_range ? mem[addr[ADDR_BITS+1:2]] : NOP;

endmodule
