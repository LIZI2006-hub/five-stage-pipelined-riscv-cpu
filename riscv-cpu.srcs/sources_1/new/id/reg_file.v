`timescale 1ns / 1ps

module reg_file(
    input wire clk,
    input wire rst,

    input wire [4:0] rs1,
    input wire [4:0] rs2,

    input wire [4:0] rd,
    input wire we,
    input wire [31:0] wdata,

    output wire [31:0] rs1_val,
    output wire [31:0] rs2_val
);

    reg [31:0] regs [1:31];

    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 1; i < 32; i = i + 1)
                regs[i] <= 0;
        end
        else if (we && rd != 0) begin
            regs[rd] <= wdata;
        end
    end

    assign rs1_val = (rs1 == 0) ? 32'b0 :
                     (!rst && we && rd == rs1) ? wdata :
                     regs[rs1];

    assign rs2_val = (rs2 == 0) ? 32'b0 :
                     (!rst && we && rd == rs2) ? wdata :
                     regs[rs2];

endmodule