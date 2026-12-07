// Memory-mapped I/O block (4 word registers, selected with addr[3:2]):
//
//   offset 0x0  LED      read / write   32-bit output register (led_out), 0 after reset
//   offset 0x4  SWITCH   read only      reads the 'switches' input; writes are ignored
//   offset 0x8  CONSOLE  write only     the low byte of the written word is a character:
//                                       console_we is 1 for that cycle with console_data;
//                                       reads return 0
//   offset 0xC  (unused)                reads 0, writes are ignored
//
// Only word accesses (funct3 = 010) reach the registers. A byte or halfword load or
// store to the I/O block is ignored: a store changes nothing, a load returns 0.
// 'sel' comes from the address decoder; with sel = 0 nothing happens and read_data is 0.
// Writes happen on the rising clock edge. rst clears the LED register and blocks
// writes (the CPU only resets its PC, so it keeps executing instruction 0 during reset).
module IoRegs (
    input  wire        clk,
    input  wire        rst,
    input  wire        sel,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    output reg  [31:0] read_data,

    input  wire [31:0] switches,        // board switches (input)
    output wire [31:0] led_out,         // LED register (output)
    output wire        led_we,          // 1 in the cycle a store to LED commits
    output wire        console_we,      // 1 in the cycle a store to CONSOLE commits
    output wire [7:0]  console_data
);

    wire word_access = (funct3 == 3'b010);
    wire [1:0] reg_sel = addr[3:2];
    wire do_write = sel & mem_write & word_access & ~rst;

    reg [31:0] led_reg;

    assign led_we       = do_write & (reg_sel == 2'd0);
    assign console_we   = do_write & (reg_sel == 2'd2);
    assign console_data = write_data[7:0];
    assign led_out      = led_reg;

    always @(posedge clk) begin
        if (rst)         led_reg <= 32'h00000000;
        else if (led_we) led_reg <= write_data;
    end

    always @(*) begin
        read_data = 32'h00000000;
        if (sel & mem_read & word_access) begin
            case (reg_sel)
                2'd0:    read_data = led_reg;
                2'd1:    read_data = switches;
                default: read_data = 32'h00000000;     // CONSOLE and the unused register
            endcase
        end
    end

endmodule
