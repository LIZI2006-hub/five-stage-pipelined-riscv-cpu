`timescale 1ns / 1ps

module id_ex(
    input wire clk,
    input wire rst,
    input wire flush,
    input wire valid_d,

    input wire [31:0] pc_d,
    input wire [31:0] pc4_d,

    input wire [4:0] rs1_d,
    input wire [4:0] rs2_d,
    input wire [4:0] rd_d,

    input wire [31:0] rs1_val_d,
    input wire [31:0] rs2_val_d,
    input wire [31:0] imm_d,

    input wire [2:0] funct3_d,
    input wire [3:0] alu_op_d,

    input wire [1:0] a_sel_d,
    input wire b_imm_d,
    input wire [1:0] flow_d,

    input wire mem_read_d,
    input wire mem_write_d,
    input wire reg_write_d,

    input wire [1:0] wb_sel_d,
    input wire [3:0] cause_d,

    output reg valid_q,

    output reg [31:0] pc_q,
    output reg [31:0] pc4_q,

    output reg [4:0] rs1_q,
    output reg [4:0] rs2_q,
    output reg [4:0] rd_q,

    output reg [31:0] rs1_val_q,
    output reg [31:0] rs2_val_q,
    output reg [31:0] imm_q,

    output reg [2:0] funct3_q,
    output reg [3:0] alu_op_q,

    output reg [1:0] a_sel_q,
    output reg b_imm_q,
    output reg [1:0] flow_q,

    output reg mem_read_q,
    output reg mem_write_q,
    output reg reg_write_q,

    output reg [1:0] wb_sel_q,
    output reg [3:0] cause_q
);

    always @(posedge clk) begin
        if (rst || flush) begin
            valid_q <= 0;

            pc_q <= 0;
            pc4_q <= 0;

            rs1_q <= 0;
            rs2_q <= 0;
            rd_q <= 0;

            rs1_val_q <= 0;
            rs2_val_q <= 0;
            imm_q <= 0;

            funct3_q <= 0;
            alu_op_q <= 0;

            a_sel_q <= 0;
            b_imm_q <= 0;
            flow_q <= 0;

            mem_read_q <= 0;
            mem_write_q <= 0;
            reg_write_q <= 0;

            wb_sel_q <= 0;
            cause_q <= 0;
        end
        else begin
            valid_q <= valid_d;

            pc_q <= pc_d;
            pc4_q <= pc4_d;

            rs1_q <= rs1_d;
            rs2_q <= rs2_d;
            rd_q <= rd_d;

            rs1_val_q <= rs1_val_d;
            rs2_val_q <= rs2_val_d;
            imm_q <= imm_d;

            funct3_q <= funct3_d;
            alu_op_q <= alu_op_d;

            a_sel_q <= a_sel_d;
            b_imm_q <= b_imm_d;
            flow_q <= flow_d;

            mem_read_q <= mem_read_d;
            mem_write_q <= mem_write_d;
            reg_write_q <= reg_write_d;

            wb_sel_q <= wb_sel_d;
            cause_q <= cause_d;
        end
    end

endmodule