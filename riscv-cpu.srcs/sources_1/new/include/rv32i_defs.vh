`ifndef RV32I_DEFS_VH
`define RV32I_DEFS_VH

// imm_kind：decoder 选择立即数格式，imm_gen 据此拼接并扩展立即数。
`define IMM_NONE 3'd0
`define IMM_I    3'd1
`define IMM_S    3'd2
`define IMM_B    3'd3
`define IMM_U    3'd4
`define IMM_J    3'd5

// alu_class：decoder 送给 alu_control，区分固定加法、R 类和 I 类运算。
`define CLASS_ADD 2'd0
`define CLASS_R   2'd1
`define CLASS_I   2'd2

// alu_op：alu_control 结合 funct3 和 bit30 生成，经 id_ex 送入 alu。
`define ALU_ADD  4'd0
`define ALU_SUB  4'd1
`define ALU_SLL  4'd2
`define ALU_SLT  4'd3
`define ALU_SLTU 4'd4
`define ALU_XOR  4'd5
`define ALU_SRL  4'd6
`define ALU_SRA  4'd7
`define ALU_OR   4'd8
`define ALU_AND  4'd9

// a_sel：decoder 生成，cpu_top 在 EX 选择 ALU 的 A 输入：rs1、当前 PC 或 0。
`define A_RS1  2'd0
`define A_PC   2'd1
`define A_ZERO 2'd2

// flow：decoder 生成，经 id_ex 送给 branch_unit，选择顺序、分支或跳转。
`define FLOW_NEXT   2'd0
`define FLOW_BRANCH 2'd1
`define FLOW_JAL    2'd2
`define FLOW_JALR   2'd3

// wb_sel：decoder 生成，wb_mux 选择 ALU 结果、加载数据或链接地址 PC+4。
// cpu_top 的 MEM 前递路径也用 WB_LINK 选择 PC+4。
`define WB_ALU  2'd0
`define WB_LOAD 2'd1
`define WB_LINK 2'd2

// cause：decoder 生成译码异常，cpu_top 补充取指、对齐及访存异常。
// 非零原因随指令传到 WB，停机时由 cpu_top 输出到 halt_cause。
`define CAUSE_OK      4'd0
`define CAUSE_FETCH   4'd1
`define CAUSE_ILLEGAL 4'd2
`define CAUSE_ECALL   4'd3
`define CAUSE_EBREAK  4'd4
`define CAUSE_TARGET  4'd5
`define CAUSE_ALIGN   4'd6
`define CAUSE_ACCESS  4'd7

/****************以下为新增宏定义******************/

// 访存func3
`define MEM_BYTE    3'b000 // LB/SB
`define MEM_HALF    3'b001 // LH/SH
`define MEM_WORD    3'b010 // LW/SW
`define MEM_BYTE_U  3'b100 // LBU
`define MEM_HALF_U  3'b101 // LHU

// DMEM的地址范围：0x00010000~0x00013FFF
// DMEM起始地址
`define DMEM_BASE_ADDR 32'h0001_0000
// DMEM存储总字节数
`define DMEM_SIZE_BYTES 32'd16384

`endif
