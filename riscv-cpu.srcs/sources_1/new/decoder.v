`timescale 1ns / 1ps
`include "rv32i_defs.vh"

module decoder(
    input wire [31:0] instr,

    output reg uses_rs1,
    output reg uses_rs2,

    output reg [2:0] imm_kind,

    output reg [1:0] alu_class,
    output reg [1:0] a_sel,
    output reg b_imm,

    output reg [1:0] flow,

    output reg mem_read,
    output reg mem_write,
    output reg reg_write,

    output reg [1:0] wb_sel,
    output reg [3:0] cause
);

    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;

    assign opcode = instr[6:0];
    assign funct3 = instr[14:12];
    assign funct7 = instr[31:25];

    always @(*) begin
        uses_rs1 = 0;
        uses_rs2 = 0;

        imm_kind = `IMM_NONE;

        alu_class = `CLASS_ADD;
        a_sel = `A_RS1;
        b_imm = 0;

        flow = `FLOW_NEXT;

        mem_read = 0;
        mem_write = 0;
        reg_write = 0;

        wb_sel = `WB_ALU;
        cause = `CAUSE_ILLEGAL;

        case (opcode)
            7'h33: begin
                if (
                    funct7 == 7'h00 ||
                    (funct7 == 7'h20 &&
                     (funct3 == 3'd0 || funct3 == 3'd5))
                ) begin
                    cause = `CAUSE_OK;
                    uses_rs1 = 1;
                    uses_rs2 = 1;
                    alu_class = `CLASS_R;
                    reg_write = 1;
                end
            end

            7'h13: begin
                if (
                    (funct3 != 3'd1 && funct3 != 3'd5) ||
                    (funct3 == 3'd1 && funct7 == 7'h00) ||
                    (funct3 == 3'd5 &&
                     (funct7 == 7'h00 || funct7 == 7'h20))
                ) begin
                    cause = `CAUSE_OK;
                    uses_rs1 = 1;
                    imm_kind = `IMM_I;
                    alu_class = `CLASS_I;
                    b_imm = 1;
                    reg_write = 1;
                end
            end

            7'h37: begin
                cause = `CAUSE_OK;
                imm_kind = `IMM_U;
                a_sel = `A_ZERO;
                b_imm = 1;
                reg_write = 1;
            end

            7'h17: begin
                cause = `CAUSE_OK;
                imm_kind = `IMM_U;
                a_sel = `A_PC;
                b_imm = 1;
                reg_write = 1;
            end

            7'h03: begin
                if (
                    funct3 == 3'd0 ||
                    funct3 == 3'd1 ||
                    funct3 == 3'd2 ||
                    funct3 == 3'd4 ||
                    funct3 == 3'd5
                ) begin
                    cause = `CAUSE_OK;
                    uses_rs1 = 1;
                    imm_kind = `IMM_I;
                    b_imm = 1;
                    mem_read = 1;
                    reg_write = 1;
                    wb_sel = `WB_LOAD;
                end
            end

            7'h23: begin
                if (
                    funct3 == 3'd0 ||
                    funct3 == 3'd1 ||
                    funct3 == 3'd2
                ) begin
                    cause = `CAUSE_OK;
                    uses_rs1 = 1;
                    uses_rs2 = 1;
                    imm_kind = `IMM_S;
                    b_imm = 1;
                    mem_write = 1;
                end
            end

            7'h63: begin
                if (
                    funct3 == 3'd0 ||
                    funct3 == 3'd1 ||
                    funct3 == 3'd4 ||
                    funct3 == 3'd5 ||
                    funct3 == 3'd6 ||
                    funct3 == 3'd7
                ) begin
                    cause = `CAUSE_OK;
                    uses_rs1 = 1;
                    uses_rs2 = 1;
                    imm_kind = `IMM_B;
                    flow = `FLOW_BRANCH;
                end
            end

            7'h6f: begin
                cause = `CAUSE_OK;
                imm_kind = `IMM_J;
                flow = `FLOW_JAL;
                reg_write = 1;
                wb_sel = `WB_LINK;
            end

            7'h67: begin
                if (funct3 == 3'd0) begin
                    cause = `CAUSE_OK;
                    uses_rs1 = 1;
                    imm_kind = `IMM_I;
                    flow = `FLOW_JALR;
                    reg_write = 1;
                    wb_sel = `WB_LINK;
                end
            end

            7'h0f: begin
                if (funct3 == 3'd0)
                    cause = `CAUSE_OK;
            end

            7'h73: begin
                if (instr == 32'h0000_0073)
                    cause = `CAUSE_ECALL;
                else if (instr == 32'h0010_0073)
                    cause = `CAUSE_EBREAK;
            end

            default: begin
            end
        endcase
    end

endmodule