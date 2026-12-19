`timescale 1ns / 1ps
`include "rv32i_defs.vh"

// 写回多路选择器：从mem_wb的候选值中选择最终的wb_data。
module wb_mux(
    input wire [31:0] result, load_data, pc4,
    input wire [1:0] wb_sel,
    output reg [31:0] wb_data
);
    always @* begin
        case (wb_sel)
            `WB_LOAD: wb_data = load_data; // LW/LB/LH/LBU/LHU
            `WB_LINK: wb_data = pc4;       // JAL/JALR写回pc+4
            default:  wb_data = result;    // ALU/LUI/AUIPC
        endcase
    end
endmodule