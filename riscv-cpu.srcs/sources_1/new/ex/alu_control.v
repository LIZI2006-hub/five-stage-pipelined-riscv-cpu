module alu_control(
    input wire [1:0] alu_class,
    input wire [2:0] funct3,
    input wire bit30,
    output reg [3:0] alu_op
);
    `include "rv32i_defs.vh"
    always @* begin
        alu_op=`ALU_ADD;
        if (alu_class!=`CLASS_ADD) case(funct3)
            0: alu_op=(alu_class==`CLASS_R && bit30)?`ALU_SUB:`ALU_ADD;
            1: alu_op=`ALU_SLL;
            2: alu_op=`ALU_SLT;
            3: alu_op=`ALU_SLTU;
            4: alu_op=`ALU_XOR;
            5: alu_op=bit30?`ALU_SRA:`ALU_SRL;
            6: alu_op=`ALU_OR;
            7: alu_op=`ALU_AND;
        endcase
    end
endmodule
