module hazard_detect(
    input wire valid_id, uses_rs1, uses_rs2,
    input wire [4:0] rs1_id, rs2_id,
    input wire valid_ex, load_ex,
    input wire [4:0] rd_ex,
    output wire stall
);
    assign stall = valid_id && valid_ex && load_ex && rd_ex!=0 &&
        ((uses_rs1 && rs1_id==rd_ex) || (uses_rs2 && rs2_id==rd_ex));
endmodule
