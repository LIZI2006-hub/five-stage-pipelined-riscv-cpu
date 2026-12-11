`timescale 1ns / 1ps
`include "rv32i_defs.vh"

// WB ???????????????????? valid?????reg_write?rd!=0?
// wb_data ?????????? WB->ID/WB->EX ?????????????????
module wb_commit(
    input wire valid_q,
    input wire [3:0] cause_q,
    input wire reg_write_q,
    input wire [4:0] rd_q,
    input wire [31:0] wb_data,
    output wire reg_we,
    output wire [4:0] reg_waddr,
    output wire [31:0] reg_wdata,
    output wire retire_valid,
    output wire retire_we
);
    assign reg_we = valid_q && (cause_q == `CAUSE_OK) && reg_write_q && (rd_q != 5'd0);
    assign reg_waddr = rd_q;
    assign reg_wdata = wb_data;
    // store?branch?FENCE ????????? cause ??????????
    assign retire_valid = valid_q && (cause_q == `CAUSE_OK);
    assign retire_we = reg_we;
endmodule
