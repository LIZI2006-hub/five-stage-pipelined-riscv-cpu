module alu(
    input wire [31:0] a, b,
    input wire [3:0] alu_op,
    output reg [31:0] result
);
    `include "rv32i_defs.vh"
    always @* case(alu_op)
        `ALU_ADD: result=a+b;
        `ALU_SUB: result=a-b;
        `ALU_SLL: result=a<<b[4:0];
        `ALU_SLT: result=$signed(a)<$signed(b);
        `ALU_SLTU: result=a<b;
        `ALU_XOR: result=a^b;
        `ALU_SRL: result=a>>b[4:0];
        `ALU_SRA: result=$signed(a)>>>b[4:0];
        `ALU_OR: result=a|b;
        `ALU_AND: result=a&b;
        default: result=0;
    endcase
endmodule
