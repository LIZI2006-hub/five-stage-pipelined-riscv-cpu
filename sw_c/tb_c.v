`timescale 1ns/1ps
// UART-level regression. Define BOARD_BAUD for the production baud rate.
module tb_c;
    reg [31:0] uart_pc [0:0];
    initial $readmemh("uart_pc.hex",uart_pc);
`ifdef BOARD_BAUD
    localparam DIV=434;
`else
    localparam DIV=12;
`endif
    reg clk=0,reset=1,rx=1;
    wire halted,tx,led;
    wire [15:0] leds;
    wire [6:0] seg;
    wire [3:0] an;
    soc #(.IMAGE("firmware_c.mem"), .UART_DIV(DIV)) dut(.clk(clk),.reset(reset),.rx(rx),.tx(tx),.led(led),
        .halted(halted),.leds(leds),.seg(seg),.an(an));
    localparam CLK_NS=20; // 50 MHz
    always #(CLK_NS/2) clk=~clk;
    localparam BIT_NS=CLK_NS*DIV;
    integer logfd,cycles=0,bytes=0,last=0,k;
    reg [7:0] data;
    initial forever begin
        @(negedge tx); #(BIT_NS/2);
        if(tx!==0) $fatal(1,"bad start bit");
        for(k=0;k<8;k=k+1) begin #BIT_NS; data[k]=tx; end
        #BIT_NS;
        if(tx!==1 || ^data===1'bx) $fatal(1,"bad UART frame");
        $fwrite(logfd,"%c",data);
        bytes=bytes+1;last=cycles;
    end

    // Reference: independently decode actual source usage from the ROM.
    wire [31:0] insn=dut.cpu.u_imem.rom[dut.cpu.ex_pc[13:2]];
    wire [6:0] op=insn[6:0];
    wire use1=op==51 || op==19 || op==3 || op==35 || op==99 || op==103;
    wire use2=op==51 || op==35 || op==99;
    wire marker=dut.cpu.ex_valid && dut.cpu.ex_mem_write && dut.cpu.result==32'h40000020;
    integer c=0,i=0,s=0,f=0,r=0,windows=0;
    reg enabled=0,stop_mem=0,verify=0;
    always @(posedge clk) if(!reset) begin
        cycles=cycles+1;
        if(halted!==0 || cycles>50000000) $fatal(1,"halt/timeout %h",dut.cpu.fetch_pc);
        if(dut.wr && dut.led_sel) $fatal(1,"legacy LED write");
        if((dut.wr || dut.rd) && dut.addr>=32'h40000020) $fatal(1,"perf leaked to IO");
        if(verify) begin
            if(c!==dut.cpu.u_perf.cycles || i!==dut.cpu.u_perf.instructions ||
               s!==dut.cpu.u_perf.stalls || f!==dut.cpu.u_perf.forwards ||
               r!==dut.cpu.u_perf.redirects) $fatal(1,"event mismatch");
            $display("WINDOW %0d %0d %0d %0d %0d %0d",dut.cpu.u_perf.tag,c,i,s,f,r);
            windows=windows+1;
        end
        verify=stop_mem;
        stop_mem=marker && dut.cpu.src2==0;
        if(marker) begin
            enabled=dut.cpu.src2!=0;
            if(enabled && dut.cpu.src2!=32'hffffffff) begin c=0;i=0;s=0;f=0;r=0;end
        end else if(enabled) begin
            c=c+1;
            if(dut.cpu.ex_valid) begin
                i=i+1;
                if((use1 && dut.cpu.fwd_a!=0)||(use2 && dut.cpu.fwd_b!=0)) f=f+1;
                if(dut.cpu.redirect) r=r+1;
                if(dut.cpu.stalled) s=s+1;
            end
        end
    end

    task command;
        input [8*64-1:0] msg;
        input integer len;
        integer b,j,previous;
        begin
            previous=bytes;
            $fdisplay(logfd,"> %0s",msg);
            @(negedge clk);
            for(b=len-1;b>=((msg=="?")?0:-1);b=b-1) begin
                rx=0; #BIT_NS;
                for(j=0;j<8;j=j+1) begin
                    rx=(b<0)?((13>>j)&1):msg[b*8+j]; #BIT_NS;
                end
                rx=1; #BIT_NS;
            end
            wait(bytes>previous);
            // The software division used for CPI can take longer than
            // one accelerated UART frame. Wait for the actual RX loop.
            while(!dut.ready || dut.cpu.fetch_pc < uart_pc[0] ||
                  dut.cpu.fetch_pc >= uart_pc[0]+16) @(negedge clk);
            $fflush(logfd);
        end
    endtask
    initial begin
        logfd=$fopen("uart.txt","w");
        repeat(4) @(negedge clk);reset=0;
        wait(bytes==7);
        command("STATS",5);
        command("SELFTEST",8);
        command("STATS",5);
        if ($test$plusargs("selftest_only")) begin
            if(windows!=5) $fatal(1,"missed window");
            $fclose(logfd);
            $display("PASS hardware windows=%0d bytes=%0d",windows,bytes);
            $finish;
        end
        command("FIB 10",6);
        command("STATS",5);
        command("SUM 100",7);
        command("STATS",5);
        command("SORT 5 2 9 1 3",14);
        command("STATS",5);
        command("test forward",12);
        command("TEST HAZARD",11);
        command("TEST BRANCH",11);
        command("TEST MEM",8);
        command("TEST ALU",8);
        command("TEST WRONG",10);
        command("HELP",4);
        command("?",1);
        command("1",1);
        if(led!==0) $fatal(1,"bare 1");
        command("@L00=1",6);
        command("0",1);
        if(led!==1) $fatal(1,"LED0");
        command("@L00=0",6);
        if(led!==0) $fatal(1,"LED0 off");
        command("@L15=1",6);
        command("@L16=1",6);
        if(leds!==16'h8000) $fatal(1,"LED15 or invalid index");
        command("@D1234",6);
        if(dut.display!==17'h11234) $fatal(1,"display");
        command("@C",2);
        if(dut.display!==0 || windows!=13) $fatal(1,"missed window or display");
        command("FIB 48",6);
        command("SUM 65536",9);
        command("SORT 2147483648",15);
        command("FIB 47",6);
        command("SORT -2147483648 2147483647 0 -3",32);
        if(windows!=15) $fatal(1,"edge cases missing");
        $fclose(logfd);
        $display("PASS hardware windows=%0d bytes=%0d",windows,bytes);
        $finish;
    end
endmodule
