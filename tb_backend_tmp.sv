`timescale 1ns/1ps
module tb_backend;
  reg clk=0, rst=1;
  always #5 clk=~clk;
  reg valid_d; reg [31:0] pc_d,pc4_d,result_d,store_data_d; reg [4:0] rd_d; reg [2:0] funct3_d; reg mr_d,mw_d,rw_d; reg [1:0] ws_d; reg [3:0] cause_d;
  wire valid_q; wire [31:0] pc_q,pc4_q,result_q,store_data_q; wire [4:0] rd_q; wire [2:0] funct3_q; wire mr_q,mw_q,rw_q; wire [1:0] ws_q; wire [3:0] cause_q;
  ex_mem u_ex(.clk(clk),.rst(rst),.valid_d(valid_d),.pc_d(pc_d),.pc4_d(pc4_d),.result_d(result_d),.store_data_d(store_data_d),.rd_d(rd_d),.funct3_d(funct3_d),.mem_read_d(mr_d),.mem_write_d(mw_d),.reg_write_d(rw_d),.wb_sel_d(ws_d),.cause_d(cause_d),.valid_q(valid_q),.pc_q(pc_q),.pc4_q(pc4_q),.result_q(result_q),.store_data_q(store_data_q),.rd_q(rd_q),.funct3_q(funct3_q),.mem_read_q(mr_q),.mem_write_q(mw_q),.reg_write_q(rw_q),.wb_sel_q(ws_q),.cause_q(cause_q));
  reg read_en,write_en; reg [31:0] addr,sd; reg [2:0] f3; wire [31:0] ld;
  data_mem u_mem(.clk(clk),.read_en(read_en),.write_en(write_en),.addr(addr),.funct3(f3),.store_data(sd),.load_data(ld));
  initial begin
    valid_d=1; pc_d=32'h20; pc4_d=32'h24; result_d=32'h10000; store_data_d=32'h80ff017f; rd_d=5; funct3_d=3'b010; mr_d=0; mw_d=1; rw_d=0; ws_d=0; cause_d=0;
    #12 rst=0; #1;
    if (!valid_q || result_q!==32'h10000) $fatal(1,"EX/MEM capture failed");
    addr=32'h10000; sd=32'h80ff017f; f3=3'b010; read_en=0; write_en=1; #10;
    write_en=0; f3=3'b001; read_en=1; #1;
    if (ld!==32'hffff80ff) $fatal(1,"LH failed: %h",ld);
    $display("backend PASS"); $finish;
  end
endmodule
