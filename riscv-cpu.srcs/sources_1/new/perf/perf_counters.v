`timescale 1ns / 1ps

// Measurement boundaries are SW instructions in MEM. EX events follow their
// instruction to MEM, and the matching retirement is sampled one cycle later.
module perf_counters(
    input wire clk, rst, halted,
    input wire control_write,
    input wire [31:0] control_data,
    input wire [2:0] index,
    input wire stall_ex, forward_ex, redirect_ex, retire_valid,
    output reg [31:0] rdata
);
    reg running, measure_wb;
    reg stall_mem, forward_mem, redirect_mem;
    reg [31:0] tag, cycles, instructions, stalls, forwards, redirects;
    wire measure_mem = running && !control_write && !halted;
    wire start = control_write && control_data != 0 && control_data != 32'hffff_ffff;

    always @(posedge clk) begin
        if (rst) begin
            running <= 0;
            tag <= 0;
            measure_wb <= 0;
            stall_mem <= 0;
            forward_mem <= 0;
            redirect_mem <= 0;
        end else begin
            // 0 freezes the result, -1 resumes it, any other value starts a new tag.
            if (control_write) running <= control_data != 0;
            if (start) tag <= control_data;
            measure_wb <= measure_mem;
            stall_mem <= stall_ex;
            forward_mem <= forward_ex;
            redirect_mem <= redirect_ex;
        end
        if (rst || start) begin
            cycles <= 0;
            instructions <= 0;
            stalls <= 0;
            forwards <= 0;
            redirects <= 0;
        end else begin
            if (measure_mem) begin
                cycles <= cycles + 1;
                if (stall_mem) stalls <= stalls + 1;
                if (forward_mem) forwards <= forwards + 1;
                if (redirect_mem) redirects <= redirects + 1;
            end
            if (measure_wb && retire_valid) instructions <= instructions + 1;
        end
    end

    always @* begin
        case (index)
            0: rdata = tag;
            1: rdata = cycles;
            2: rdata = instructions;
            3: rdata = stalls;
            4: rdata = forwards;
            5: rdata = redirects;
            default: rdata = 0;
        endcase
    end
endmodule
