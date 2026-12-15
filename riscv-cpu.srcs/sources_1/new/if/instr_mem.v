`timescale 1ns / 1ps

module instr_mem #(parameter IMAGE="firmware_c.mem")(
    input wire [31:0] addr,
    output reg [31:0] instr,
    output reg fetch_fault
    );
    
    reg [31:0] rom [0:4095];

    initial begin
        $readmemh(IMAGE, rom);
    end

    always @(*) begin
        if (addr < 32'h0000_4000 && addr[1:0] == 2'b00) begin
            instr = rom[addr[13:2]];
              fetch_fault = 0;
        end
        else begin
            instr = 0;
            fetch_fault = 1;
        end
    end

endmodule
