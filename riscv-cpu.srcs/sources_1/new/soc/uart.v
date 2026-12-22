module uart #(parameter DIV=434)(input clk, reset, rx, input send, pop,
    input [7:0] din, output tx, ready, valid, output [7:0] dout);
    localparam CW=$clog2(DIV);
    reg [CW-1:0] tx_timer, rx_timer;
    reg [9:0] frame;
    reg [3:0] remaining;
    assign tx=frame[0];
    assign ready=(remaining==0);
    always @(posedge clk) begin
        if(reset) begin frame<=10'h3ff; remaining<=0; tx_timer<=0; end
        else if(send && ready) begin
            frame<={1'b1,din,1'b0}; remaining<=10; tx_timer<=DIV-1;
        end else if(!ready) begin
            if(tx_timer!=0) tx_timer<=tx_timer-1'b1;
            else begin
                frame<={1'b1,frame[9:1]}; remaining<=remaining-1'b1; tx_timer<=DIV-1;
            end
        end
    end
    (* ASYNC_REG="TRUE" *) reg [1:0] synchronizer=3;
    always @(posedge clk) synchronizer<={synchronizer[0],rx};
    wire sample=synchronizer[1];
    localparam IDLE=0, START=1, BITS=2, STOP=3;
    reg [1:0] state;
    reg [2:0] bit_index;
    reg [7:0] incoming;
    // A valid stop bit commits the assembled byte to a 16-entry RX FIFO.
    reg [7:0] fifo[0:15];
    reg [4:0] head, tail;
    assign valid=head!=tail;
    assign dout=valid?fifo[tail[3:0]]:0;
    wire full=(head-tail)==5'd16;
    always @(posedge clk) begin
        if(reset) begin state<=IDLE; head<=0; tail<=0; rx_timer<=0; end
        else begin
            if(pop && valid) tail<=tail+1'b1;
            if(state==IDLE) begin
                if(!sample) begin state<=START; rx_timer<=DIV/2-1; end
            end else if(rx_timer!=0) rx_timer<=rx_timer-1'b1;
            else begin
                rx_timer<=DIV-1;
                case(state)
                START: begin state<=sample?IDLE:BITS; bit_index<=0; end
                BITS: begin
                    incoming[bit_index]<=sample;
                    bit_index<=bit_index+1'b1;
                    if(bit_index==7) state<=STOP;
                end
                STOP: begin
                    if(sample && (!full || pop)) begin fifo[head[3:0]]<=incoming; head<=head+1'b1; end
                    state<=IDLE;
                end
                endcase
            end
        end
    end
endmodule
