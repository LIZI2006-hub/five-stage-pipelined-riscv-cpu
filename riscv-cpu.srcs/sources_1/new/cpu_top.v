`timescale 1ns / 1ps

module cpu_top #(parameter IMAGE="firmware_c.mem")(
    input wire clk, rst,
    output wire halted,
    output wire [3:0] halt_cause,
    output wire [31:0] halt_pc,
    output wire retire_valid,
    output wire [31:0] retire_pc,
    output wire retire_we,
    output wire [4:0] retire_rd,
    output wire [31:0] retire_wdata,
    output wire io_read, io_write,
    output wire [31:0] io_addr, io_wdata,
    input wire [31:0] io_rdata
);
    `include "rv32i_defs.vh"
    wire [31:0] fetch_pc, fetch_pc4, fetch_next, instruction, target;
    wire stalled, redirect, blocked, fetch_fault;
    wire accept_fetch=!blocked && (redirect || !stalled);
    pc_reg u_pc(.clk(clk),.rst(rst),.en(accept_fetch),.next_pc(fetch_next),.pc(fetch_pc));
    next_pc u_next(.pc(fetch_pc),.redirect(redirect),.target(target),.pc4(fetch_pc4),.next_pc(fetch_next));
    instr_mem #(.IMAGE(IMAGE)) u_imem(.addr(fetch_pc),.instr(instruction),.fetch_fault(fetch_fault));

    wire id_valid;
    wire [31:0] id_pc;
    wire [31:0] id_pc4;
    wire [31:0] id_instr;
    wire id_fetch_fault;
    if_id u_if_id(
        .clk(clk),
        .rst(rst),
        .flush(blocked || redirect),
        .en(!stalled),
        .valid_d(1'b1),
        .valid_q(id_valid),
        .pc_d(fetch_pc),
        .pc_q(id_pc),
        .pc4_d(fetch_pc4),
        .pc4_q(id_pc4),
        .instr_d(instruction),
        .instr_q(id_instr),
        .fetch_fault_d(fetch_fault),
        .fetch_fault_q(id_fetch_fault));

    wire [4:0] rs1=id_instr[19:15], rs2=id_instr[24:20], rd=id_instr[11:7];
    wire [31:0] val1, val2, imm;
    wire [2:0] imm_kind;
    wire [1:0] alu_class, a_sel, flow, wb_sel;
    wire [3:0] decoded_cause, alu_op;
    wire uses_rs1, uses_rs2, b_imm, mem_read, mem_write, reg_write;
    decoder u_decode(.instr(id_instr),.uses_rs1(uses_rs1),.uses_rs2(uses_rs2),
        .imm_kind(imm_kind),.alu_class(alu_class),.a_sel(a_sel),.b_imm(b_imm),.flow(flow),
        .mem_read(mem_read),.mem_write(mem_write),.reg_write(reg_write),.wb_sel(wb_sel),.cause(decoded_cause));
    reg_file u_regs(.clk(clk),.rst(rst),.rs1(rs1),.rs2(rs2),.rd(retire_rd),
        .we(retire_we),.wdata(retire_wdata),.rs1_val(val1),.rs2_val(val2));
    imm_gen u_imm(.instr(id_instr),.imm_kind(imm_kind),.imm(imm));
    alu_control u_control(.alu_class(alu_class),.funct3(id_instr[14:12]),.bit30(id_instr[30]),.alu_op(alu_op));

    wire ex_valid;
    wire [31:0] ex_pc;
    wire [31:0] ex_pc4;
    wire [4:0] ex_rs1;
    wire [4:0] ex_rs2;
    wire [4:0] ex_rd;
    wire [31:0] ex_rs1_val;
    wire [31:0] ex_rs2_val;
    wire [31:0] ex_imm;
    wire [2:0] ex_funct3;
    wire [3:0] ex_alu_op;
    wire [1:0] ex_a_sel;
    wire ex_b_imm;
    wire [1:0] ex_flow;
    wire ex_mem_read;
    wire ex_mem_write;
    wire ex_reg_write;
    wire [1:0] ex_wb_sel;
    wire [3:0] ex_cause;
    id_ex u_id_ex(
        .clk(clk),
        .rst(rst),
        .flush(blocked || redirect || stalled),
        .valid_d(id_valid),
        .valid_q(ex_valid),
        .pc_d(id_pc),
        .pc_q(ex_pc),
        .pc4_d(id_pc4),
        .pc4_q(ex_pc4),
        .rs1_d(rs1),
        .rs1_q(ex_rs1),
        .rs2_d(rs2),
        .rs2_q(ex_rs2),
        .rd_d(rd),
        .rd_q(ex_rd),
        .rs1_val_d(val1),
        .rs1_val_q(ex_rs1_val),
        .rs2_val_d(val2),
        .rs2_val_q(ex_rs2_val),
        .imm_d(imm),
        .imm_q(ex_imm),
        .funct3_d(id_instr[14:12]),
        .funct3_q(ex_funct3),
        .alu_op_d(alu_op),
        .alu_op_q(ex_alu_op),
        .a_sel_d(a_sel),
        .a_sel_q(ex_a_sel),
        .b_imm_d(b_imm),
        .b_imm_q(ex_b_imm),
        .flow_d(flow),
        .flow_q(ex_flow),
        .mem_read_d(mem_read),
        .mem_read_q(ex_mem_read),
        .mem_write_d(mem_write),
        .mem_write_q(ex_mem_write),
        .reg_write_d(reg_write),
        .reg_write_q(ex_reg_write),
        .wb_sel_d(wb_sel),
        .wb_sel_q(ex_wb_sel),
        .cause_d(id_fetch_fault ? `CAUSE_FETCH : decoded_cause),
        .cause_q(ex_cause));

    hazard_detect u_hazard(.valid_id(id_valid),.uses_rs1(uses_rs1),.uses_rs2(uses_rs2),
        .rs1_id(rs1),.rs2_id(rs2),.valid_ex(ex_valid),.load_ex(ex_mem_read),.rd_ex(ex_rd),.stall(stalled));
    wire [31:0] result, src1, src2;
    wire taken;
    wire [31:0] alu_a=(ex_a_sel==`A_PC)?ex_pc:(ex_a_sel==`A_ZERO)?0:src1;
    alu u_alu(.a(alu_a),.b(ex_b_imm?ex_imm:src2),.alu_op(ex_alu_op),.result(result));
    branch_unit u_branch(.pc(ex_pc),.imm(ex_imm),.src1(src1),.src2(src2),
        .flow(ex_flow),.funct3(ex_funct3),.taken(taken),.target(target));
    wire is_access=ex_mem_read || ex_mem_write;
    wire unaligned=(ex_funct3[1:0]==2 && result[1:0]!=0) || (ex_funct3[1:0]==1 && result[0]);
    // Natural alignment guarantees an in-range RAM access fits wholly in its word.
    wire in_ram=result[31:14]==18'd4;
    // 0x40000020 is the measurement control/tag. The five counters are read-only.
    wire in_perf = result[31:5] == (32'h40000020 >> 5) && ex_funct3 == `MEM_WORD &&
                   (result[4:2] == 0 || (ex_mem_read && result[4:2] <= 5));
    wire in_io=(result==32'h40000000 || result==32'h40000008 ||
                ((result==32'h4000000c || result==32'h40000010) && ex_funct3==3'b010) ||
                (result==32'h40000004 && ex_mem_read));
    wire [3:0] final_cause=(ex_cause!=0)?ex_cause:
        (taken && target[1:0]!=0)?`CAUSE_TARGET:
        (is_access && unaligned)?`CAUSE_ALIGN:
        (is_access && !in_ram && !in_io && !in_perf)?`CAUSE_ACCESS:`CAUSE_OK;
    assign redirect=ex_valid && final_cause==0 && taken;

    wire mem_valid;
    wire [31:0] mem_pc;
    wire [31:0] mem_pc4;
    wire [31:0] mem_result;
    wire [31:0] mem_store_data;
    wire [4:0] mem_rd;
    wire [2:0] mem_funct3;
    wire mem_mem_read;
    wire mem_mem_write;
    wire mem_reg_write;
    wire [1:0] mem_wb_sel;
    wire [3:0] mem_cause;
    ex_mem u_ex_mem(
        .clk(clk),
        .rst(rst),
        .valid_d(ex_valid),
        .valid_q(mem_valid),
        .pc_d(ex_pc),
        .pc_q(mem_pc),
        .pc4_d(ex_pc4),
        .pc4_q(mem_pc4),
        .result_d(result),
        .result_q(mem_result),
        .store_data_d(src2),
        .store_data_q(mem_store_data),
        .rd_d(ex_rd),
        .rd_q(mem_rd),
        .funct3_d(ex_funct3),
        .funct3_q(mem_funct3),
        .mem_read_d(ex_mem_read),
        .mem_read_q(mem_mem_read),
        .mem_write_d(ex_mem_write),
        .mem_write_q(mem_mem_write),
        .reg_write_d(ex_reg_write),
        .reg_write_q(mem_reg_write),
        .wb_sel_d(ex_wb_sel),
        .wb_sel_q(mem_wb_sel),
        .cause_d(final_cause),
        .cause_q(mem_cause));

    wire [1:0] fwd_a, fwd_b;
    wire mem_produces=mem_valid && mem_cause==0 && mem_reg_write && mem_rd!=0;
    forward_unit u_forward(.rs1_ex(ex_rs1),.rs2_ex(ex_rs2),.rd_mem(mem_rd),.rd_wb(retire_rd),
        .write_mem(mem_produces),.load_mem(mem_mem_read),.write_wb(retire_we),.fwd_a(fwd_a),.fwd_b(fwd_b));
    wire [31:0] mem_value=(mem_wb_sel==`WB_LINK)?mem_pc4:mem_result;
    assign src1=fwd_a==1?mem_value:fwd_a==2?retire_wdata:ex_rs1_val;
    assign src2=fwd_b==1?mem_value:fwd_b==2?retire_wdata:ex_rs2_val;
    wire access_ok=!rst && !halted && mem_valid && mem_cause==0;
    wire io_sel=mem_result[31:14]!=18'd4;
    wire perf_sel = mem_result[31:5] == (32'h40000020 >> 5);
    assign io_read=access_ok && io_sel && !perf_sel && mem_mem_read;
    assign io_write=access_ok && io_sel && !perf_sel && mem_mem_write;
    assign io_addr=mem_result;
    assign io_wdata=mem_store_data;
    wire [31:0] ram_data;
    data_mem u_dmem(.clk(clk),.read_en(access_ok && !io_sel && mem_mem_read),
        .write_en(access_ok && !io_sel && mem_mem_write),.addr(mem_result),.funct3(mem_funct3),
        .store_data(mem_store_data),.load_data(ram_data));
    // Keep only real source dependencies. An immediate may alias an rd number.
    reg use_a_ex, use_b_ex;
    always @(posedge clk) begin
        if (rst || blocked || redirect || stalled || !id_valid) begin
            use_a_ex <= 0;
            use_b_ex <= 0;
        end else begin
            use_a_ex <= uses_rs1;
            use_b_ex <= uses_rs2;
        end
    end
    wire forwarded = ex_valid && final_cause == 0 &&
                     ((use_a_ex && fwd_a != 0) || (use_b_ex && fwd_b != 0));
    wire [31:0] perf_data;
    perf_counters u_perf(
        .clk(clk), .rst(rst), .halted(halted),
        .control_write(access_ok && perf_sel && mem_mem_write && mem_result[4:2] == 0),
        .control_data(mem_store_data), .index(mem_result[4:2]),
        .stall_ex(stalled && !blocked && !redirect), .forward_ex(forwarded),
        .redirect_ex(redirect), .retire_valid(retire_valid), .rdata(perf_data));
    wire [31:0] io_value=perf_sel ? perf_data :
        (mem_funct3==0)?{{24{io_rdata[7]}},io_rdata[7:0]}:io_rdata;

    wire wb_valid;
    wire [31:0] wb_pc;
    wire [31:0] wb_pc4;
    wire [31:0] wb_result;
    wire [31:0] wb_load_data;
    wire [4:0] wb_rd;
    wire wb_reg_write;
    wire [1:0] wb_wb_sel;
    wire [3:0] wb_cause;
    mem_wb u_mem_wb(
        .clk(clk),
        .rst(rst),
        .valid_d(mem_valid),
        .valid_q(wb_valid),
        .pc_d(mem_pc),
        .pc_q(wb_pc),
        .pc4_d(mem_pc4),
        .pc4_q(wb_pc4),
        .result_d(mem_result),
        .result_q(wb_result),
        .load_data_d(io_sel ? io_value : ram_data),
        .load_data_q(wb_load_data),
        .rd_d(mem_rd),
        .rd_q(wb_rd),
        .reg_write_d(mem_reg_write),
        .reg_write_q(wb_reg_write),
        .wb_sel_d(mem_wb_sel),
        .wb_sel_q(wb_wb_sel),
        .cause_d(mem_cause),
        .cause_q(wb_cause));

    wb_mux u_wb(.result(wb_result),.load_data(wb_load_data),.pc4(wb_pc4),.wb_sel(wb_wb_sel),.wb_data(retire_wdata));
    assign retire_valid=!rst && !halted && wb_valid && wb_cause==0;
    assign retire_we=retire_valid && wb_reg_write && wb_rd!=0;
    assign retire_rd=wb_rd;
    assign retire_pc=wb_pc;
    reg stopped;
    reg [31:0] stopped_pc;
    reg [3:0] stopped_cause;
    assign halted=stopped;
    assign halt_pc=stopped_pc;
    assign halt_cause=stopped_cause;
    assign blocked=halted || (ex_valid && final_cause!=0) || (mem_valid && mem_cause!=0) || (wb_valid && wb_cause!=0);
    always @(posedge clk) begin
        if(rst) begin stopped<=0; stopped_pc<=0; stopped_cause<=0; end
        else if(wb_valid && wb_cause!=0) begin
            stopped<=1; stopped_pc<=wb_pc; stopped_cause<=wb_cause;
        end
    end
endmodule
