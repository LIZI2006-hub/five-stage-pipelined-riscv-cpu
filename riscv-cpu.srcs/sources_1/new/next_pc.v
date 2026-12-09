`timescale 1ns / 1ps

module next_pc(
    input wire [31:0] pc,
    input wire redirect,
    input wire [31:0] target,
    output wire [31:0] pc4, next_pc
    );
    assign pc4 = pc + 32'd4;
    assign next_pc = redirect ? target : pc4;
endmodule
