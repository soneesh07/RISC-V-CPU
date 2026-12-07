// Part 14 Step 2: forwarding unit (combinational)
// forward_a / forward_b: 00 = ID/EX value, 10 = EX/MEM, 01 = MEM/WB
module ForwardingUnit (
    input  wire [4:0] id_ex_rs1,
    input  wire [4:0] id_ex_rs2,
    input  wire [4:0] ex_mem_rd,
    input  wire       ex_mem_reg_write,
    input  wire [4:0] mem_wb_rd,
    input  wire       mem_wb_reg_write,
    output wire [1:0] forward_a,
    output wire [1:0] forward_b
);
    wire ex_ok = ex_mem_reg_write && (ex_mem_rd != 5'd0);
    wire wb_ok = mem_wb_reg_write && (mem_wb_rd != 5'd0);

    // EX/MEM is newer, so it has priority
    assign forward_a = (ex_ok && ex_mem_rd == id_ex_rs1) ? 2'b10 :
                       (wb_ok && mem_wb_rd == id_ex_rs1) ? 2'b01 : 2'b00;
    assign forward_b = (ex_ok && ex_mem_rd == id_ex_rs2) ? 2'b10 :
                       (wb_ok && mem_wb_rd == id_ex_rs2) ? 2'b01 : 2'b00;
endmodule
