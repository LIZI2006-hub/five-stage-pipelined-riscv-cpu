`timescale 1ns / 1ps

module pc_reg(
    input wire clk, rst, en,
    input wire [31:0] next_pc,
    output reg [31:0] pc
    );
    always@(posedge clk) begin
        if (rst)
            pc <= 0;
        else if (en)
            pc <= next_pc;
    end
endmodule
