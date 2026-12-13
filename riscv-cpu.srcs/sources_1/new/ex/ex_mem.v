module ex_mem(
    input wire clk, rst, valid_d,
    input wire [31:0] pc_d, pc4_d, result_d, store_data_d,
    input wire [4:0] rd_d,
    input wire [2:0] funct3_d,
    input wire mem_read_d, mem_write_d, reg_write_d,
    input wire [1:0] wb_sel_d,
    input wire [3:0] cause_d,
    output reg valid_q,
    output reg [31:0] pc_q, pc4_q, result_q, store_data_q,
    output reg [4:0] rd_q,
    output reg [2:0] funct3_q,
    output reg mem_read_q, mem_write_q, reg_write_q,
    output reg [1:0] wb_sel_q,
    output reg [3:0] cause_q
);
    always @(posedge clk) begin
        if (rst) begin
            valid_q <= 0;
            pc_q <= 0;
            pc4_q <= 0;
            result_q <= 0;
            store_data_q <= 0;
            rd_q <= 0;
            funct3_q <= 0;
            mem_read_q <= 0;
            mem_write_q <= 0;
            reg_write_q <= 0;
            wb_sel_q <= 0;
            cause_q <= 0;
        end else begin
            valid_q <= valid_d;
            pc_q <= pc_d;
            pc4_q <= pc4_d;
            result_q <= result_d;
            store_data_q <= store_data_d;
            rd_q <= rd_d;
            funct3_q <= funct3_d;
            mem_read_q <= mem_read_d;
            mem_write_q <= mem_write_d;
            reg_write_q <= reg_write_d;
            wb_sel_q <= wb_sel_d;
            cause_q <= cause_d;
        end
    end
endmodule
