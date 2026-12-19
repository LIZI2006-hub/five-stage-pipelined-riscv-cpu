module sevenseg(input clk, reset, enable, input [15:0] digits,
    output reg [6:0] seg, output [3:0] an);
    // 25 MHz: dwell for 1 ms per digit. AN0 selects the rightmost digit.
    reg [14:0] count;
    reg [1:0] index;
    reg [3:0] active_an;
    reg [3:0] digit;
    assign an=enable ? active_an : 4'b1111;
    always @* case(index)
        0: digit=digits[3:0];
        1: digit=digits[7:4];
        2: digit=digits[11:8];
        3: digit=digits[15:12];
    endcase

    // Active-low segment outputs ordered g,f,e,d,c,b,a.
    function [6:0] decode;
        input [3:0] value;
        begin
            case(value)
                0: decode=7'b1000000;
                1: decode=7'b1111001;
                2: decode=7'b0100100;
                3: decode=7'b0110000;
                4: decode=7'b0011001;
                5: decode=7'b0010010;
                6: decode=7'b0000010;
                7: decode=7'b1111000;
                8: decode=7'b0000000;
                9: decode=7'b0010000;
                default: decode=7'b1111111;
            endcase
        end
    endfunction

    always @(posedge clk) begin
        if(reset || !enable) begin
            count<=0;
            index<=0;
            seg<=7'b1111111;
            active_an<=4'b1111;
        end else if(count==15'd24999) begin
            count<=0;
            index<=index+1'b1;
            active_an<=4'b1111;
        end else begin
            count<=count+1'b1;
            // Change segment data with the anodes disabled.
            if(count==0) seg<=decode(digit);
            if(count==1) active_an<=~(4'b0001<<index);
        end
    end
endmodule
