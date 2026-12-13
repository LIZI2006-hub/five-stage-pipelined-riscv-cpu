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

    // 四个字节通道共用字地址，每个通道仅需一个写端口。
    // cpu_top 已检查访问范围及自然对齐。组合读、上升沿写。
    localparam WORDS = DEPTH_BYTES / 4;
    wire [31:0] offset = addr - `DMEM_BASE_ADDR;
    wire [$clog2(WORDS)-1:0] word_index = offset[$clog2(WORDS)+1:2];
    wire [31:0] read_word;
    reg [3:0] byte_en;
    reg [31:0] write_word;

    always @* begin
        byte_en = 4'b0000;
        write_word = store_data;
        case (funct3)
            `MEM_BYTE: begin
                byte_en = 4'b0001 << offset[1:0];
                write_word = {4{store_data[7:0]}};
            end
            `MEM_HALF: begin
                byte_en = offset[1] ? 4'b1100 : 4'b0011;
                write_word = {2{store_data[15:0]}};
            end
            `MEM_WORD: byte_en = 4'b1111;
            default: byte_en = 4'b0000;
        endcase
    end

    genvar k;
    generate
        for (k = 0; k < 4; k = k + 1) begin : lane
            (* ram_style = "distributed" *) reg [7:0] mem [0:WORDS-1];
            integer i;
            initial begin
                for (i = 0; i < WORDS; i = i + 1)
                    mem[i] = 8'h00;
            end
            always @(posedge clk) begin
                if (write_en && byte_en[k])
                    mem[word_index] <= write_word[k*8 +: 8];
            end
            assign read_word[k*8 +: 8] = mem[word_index];
        end
    endgenerate

    wire [7:0] byte_val = read_word[offset[1:0]*8 +: 8];
    wire [15:0] half_val = offset[1] ? read_word[31:16] : read_word[15:0];
    reg [31:0] load_data_reg;
    always @* begin
        case (funct3)
            `MEM_BYTE:   load_data_reg = {{24{byte_val[7]}}, byte_val};
            `MEM_HALF:   load_data_reg = {{16{half_val[15]}}, half_val};
            `MEM_WORD:   load_data_reg = read_word;
            `MEM_BYTE_U: load_data_reg = {24'b0, byte_val};
            `MEM_HALF_U: load_data_reg = {16'b0, half_val};
            default:     load_data_reg = 32'b0;
        endcase
    end
    assign load_data = read_en ? load_data_reg : 32'b0;
endmodule
