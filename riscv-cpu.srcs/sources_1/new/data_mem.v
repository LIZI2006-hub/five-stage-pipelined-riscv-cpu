`timescale 1ns / 1ps
`include "rv32i_defs.vh"

// DRAM为16KiB字节数组，小端；组合读、上升沿写
module data_mem #(
    parameter integer DEPTH_BYTES = 16384
)(
    input  wire        clk,
    input  wire        read_en,
    input  wire        write_en,
    input  wire [31:0] addr,    // ex_mem.result_q
    input  wire [2:0]  funct3,
    input  wire [31:0] store_data,
    output wire [31:0] load_data
);

    reg [31:0] load_data_reg;

    // 初始化DRAM，开机时全部清零
    reg [7:0] mem [0:DEPTH_BYTES-1];    // *未指定存储器类型
    integer i;
    initial begin
        for (i = 0; i < DEPTH_BYTES; i = i + 1)
            mem[i] = 8'h00;
    end

    // 计算相对于DMEM有效地址的偏移量
    wire [31:0] offset = addr - `DMEM_BASE_ADDR;

    // Store：地址来自ex_mem.result_q，数据来自ex_mem.store_data_q
    // 地址对齐检查和边界检查都在顶层模块中进行，信息整合到write_en中
    always @(posedge clk) begin
        if (write_en) begin
            case (funct3)
                `MEM_BYTE: begin
                    mem[offset] <= store_data[7:0];
                end
                `MEM_HALF: begin
                    mem[offset] <= store_data[7:0];
                    mem[offset + 1] <= store_data[15:8];
                end
                `MEM_WORD: begin
                    mem[offset] <= store_data[7:0];
                    mem[offset + 1] <= store_data[15:8];
                    mem[offset + 2] <= store_data[23:16];
                    mem[offset + 3] <= store_data[31:24];
                end
                default: ;  // 不写入任何数据
            endcase
        end
    end

    // Load：组合读，load_data在同一拍供mem_wb锁存
    // 对齐检查和边界检查在顶层模块中进行，信息整合在read_en中
    always @(*) begin
        load_data_reg = 32'h0;
        if (read_en) begin
            case (funct3)
                `MEM_BYTE: 
                    load_data_reg = {{24{mem[offset][7]}}, mem[offset]};
                `MEM_HALF: 
                    load_data_reg = {{16{mem[offset + 1][7]}}, mem[offset + 1], mem[offset]};
                `MEM_WORD: 
                    load_data_reg = {mem[offset + 3], mem[offset + 2], mem[offset + 1], mem[offset]};
                `MEM_BYTE_U:
                    load_data_reg = {24'b0, mem[offset]};
                `MEM_HALF_U: 
                    load_data_reg = {16'b0, mem[offset + 1], mem[offset]};
                default: load_data_reg = 32'h0;
            endcase
        end
    end

    assign load_data = load_data_reg;

endmodule