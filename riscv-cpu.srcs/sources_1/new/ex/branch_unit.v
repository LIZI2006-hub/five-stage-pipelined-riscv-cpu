module branch_unit(
    input wire [31:0] pc, imm, src1, src2,
    input wire [1:0] flow,
    input wire [2:0] funct3,
    output reg taken,
    output reg [31:0] target
);
    `include "rv32i_defs.vh"
    always @* begin
        target=(flow==`FLOW_JALR)?((src1+imm)&32'hfffffffe):pc+imm;
        taken=(flow==`FLOW_JAL || flow==`FLOW_JALR);
        if (flow==`FLOW_BRANCH) case(funct3)
            0: taken=src1==src2;
            1: taken=src1!=src2;
            4: taken=$signed(src1)<$signed(src2);
            5: taken=$signed(src1)>=$signed(src2);
            6: taken=src1<src2;
            7: taken=src1>=src2;
            default: taken=0;
        endcase
    end
endmodule
