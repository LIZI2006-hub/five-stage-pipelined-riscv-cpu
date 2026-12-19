module forward_unit(
    input wire [4:0] rs1_ex, rs2_ex, rd_mem, rd_wb,
    input wire write_mem, load_mem, write_wb,
    output wire [1:0] fwd_a, fwd_b
);
    function [1:0] select_source;
        input [4:0] source, mem_rd, wb_rd;
        input mem_we, is_load, wb_we;
        begin
            if (source==0) select_source=0;
            else if (mem_we && source==mem_rd) select_source=is_load ? 0 : 1;
            else if (wb_we && source==wb_rd) select_source=2;
            else select_source=0;
        end
    endfunction
    assign fwd_a=select_source(rs1_ex,rd_mem,rd_wb,write_mem,load_mem,write_wb);
    assign fwd_b=select_source(rs2_ex,rd_mem,rd_wb,write_mem,load_mem,write_wb);
endmodule
