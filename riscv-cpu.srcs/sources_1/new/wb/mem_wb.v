`timescale 1ns / 1ps
`include "rv32i_defs.vh"

// mem_wb保存并传递pc、pc+4、ALU结果、load值、目的寄存器编号、写回控制和故障原因等信息
module mem_wb(
    input wire clk, input wire rst,
    input wire valid_d,
    input wire [31:0] pc_d, pc4_d, result_d, load_data_d,
    input wire [4:0] rd_d,
    input wire reg_write_d,
    input wire [1:0] wb_sel_d,
    input wire [3:0] cause_d,
    output reg valid_q,
    output reg [31:0] pc_q, pc4_q, result_q, load_data_q,
    output reg [4:0] rd_q,
    output reg reg_write_q,
    output reg [1:0] wb_sel_q,
    output reg [3:0] cause_q
);
    
    always @(posedge clk) begin
        if (rst) begin
            valid_q      <= 1'b0;
            pc_q         <= 32'b0;
            pc4_q        <= 32'b0;
            result_q     <= 32'b0;
            load_data_q  <= 32'b0;
            rd_q         <= 5'b0;
            reg_write_q  <= 1'b0;
            wb_sel_q     <= `WB_ALU;
            cause_q      <= `CAUSE_OK;
        end else begin
            valid_q      <= valid_d;
            pc_q         <= pc_d;
            pc4_q        <= pc4_d;
            result_q     <= result_d;
            load_data_q  <= load_data_d;
            rd_q         <= rd_d;
            reg_write_q  <= reg_write_d;
            wb_sel_q     <= wb_sel_d;
            cause_q      <= cause_d;
        end
    end
endmodule
