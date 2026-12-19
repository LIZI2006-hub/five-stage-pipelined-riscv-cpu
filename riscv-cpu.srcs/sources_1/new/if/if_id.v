`timescale 1ns / 1ps

module if_id(
    input wire clk, rst, flush, en, valid_d,
    input wire [31:0] pc_d, pc4_d, instr_d,
    input wire fetch_fault_d,
    output reg valid_q,
    output reg [31:0] pc_q, pc4_q, instr_q,
    output reg fetch_fault_q
    );
    
    always @(posedge clk) begin
        if (rst | ~rst & flush) begin
            valid_q <= 0;
            pc_q <= 0;
            pc4_q <= 0;
            instr_q <= 0;
            fetch_fault_q <= 0;
        end else if (en) begin
            valid_q <= valid_d;
            pc_q <= pc_d;
            pc4_q <= pc4_d;
            instr_q <= instr_d;
            fetch_fault_q <= fetch_fault_d;
        end
    end
endmodule
