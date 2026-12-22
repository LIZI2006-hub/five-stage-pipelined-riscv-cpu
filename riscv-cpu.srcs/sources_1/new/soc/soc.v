module soc #(parameter IMAGE="firmware_c.mem", UART_DIV=434)
    (input clk, reset, rx, output tx, output led, output halted,
     output reg [15:0] leds, output [6:0] seg, output [3:0] an);
    wire rd, wr, ready, valid;
    wire [31:0] addr, wdata, pc;
    wire [3:0] cause;
    wire [7:0] received;
    wire data_sel=addr==32'h40000000;
    wire status_sel=addr==32'h40000004;
    wire led_sel=addr==32'h40000008;
    wire leds_sel=addr==32'h4000000c;
    wire display_sel=addr==32'h40000010;
    reg [16:0] display;
    assign led=leds[0];
    reg [31:0] rdata;
    always @* begin
        case(addr)
            32'h40000000: rdata={24'd0,received};
            32'h40000004: rdata={30'd0,valid,ready};
            32'h40000008: rdata={31'd0,led};
            32'h4000000c: rdata={16'd0,leds};
            32'h40000010: rdata={15'd0,display};
            default:      rdata=0;
        endcase
    end
    cpu_top #(.IMAGE(IMAGE)) cpu(.clk(clk),.rst(reset),.halted(halted),.halt_pc(pc),.halt_cause(cause),
        .io_read(rd),.io_write(wr),.io_addr(addr),.io_wdata(wdata),.io_rdata(rdata),
        .retire_valid(),.retire_pc(),.retire_we(),.retire_rd(),.retire_wdata());
    uart #(.DIV(UART_DIV)) serial(.clk(clk),.reset(reset),.rx(rx),.tx(tx),
        .send(wr && data_sel),.din(wdata[7:0]),.ready(ready),
        .pop(rd && data_sel),.valid(valid),.dout(received));
    always @(posedge clk) begin
        if(reset) begin
            leds<=0;
            display<=0;
        end else begin
            if(wr && led_sel) leds[0]<=wdata[0];
            if(wr && leds_sel) leds<=wdata[15:0];
            if(wr && display_sel) display<=wdata[16:0];
        end
    end
    sevenseg display_scan(.clk(clk),.reset(reset),.enable(display[16]),
        .digits(display[15:0]),.seg(seg),.an(an));
endmodule
