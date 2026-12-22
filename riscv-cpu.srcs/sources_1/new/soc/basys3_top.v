`timescale 1ns / 1ps

// Basys 3 board adapter. The SoC and UART run at 50 MHz.
module basys3_top(
    input wire clk100, btnC, rx,
    output wire tx,
    output wire [15:0] leds,
    output wire [6:0] seg,
    output wire [3:0] an,
    output wire dp
);
    wire clk50_raw, clk50, feedback, locked;
    PLLE2_BASE #(
        .CLKIN1_PERIOD(10.0),
        .DIVCLK_DIVIDE(1),
        .CLKFBOUT_MULT(10),
        .CLKOUT0_DIVIDE(20)
    ) pll (
        .CLKIN1(clk100), .CLKFBIN(feedback), .CLKFBOUT(feedback),
        .CLKOUT0(clk50_raw), .CLKOUT1(), .CLKOUT2(), .CLKOUT3(),
        .CLKOUT4(), .CLKOUT5(), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0)
    );
    BUFG sys_clock (.I(clk50_raw), .O(clk50));

    // Hold reset through startup and button bounce, then release synchronously.
    (* ASYNC_REG = "TRUE" *) reg [1:0] button_sync = 2'b11;
    (* ASYNC_REG = "TRUE" *) reg [1:0] lock_sync = 2'b00;
    // Saturate on bit 19 after 2^19 cycles (10.49 ms at 50 MHz).
    // Drive the reset tree from a single register bit, not a wide reduction.
    reg [19:0] stable = 0;
    wire reset = !stable[19];
    always @(posedge clk50) begin
        button_sync <= {button_sync[0], btnC};
        lock_sync <= {lock_sync[0], locked};
        if (!lock_sync[1] || button_sync[1])
            stable <= 0;
        else if (reset)
            stable <= stable + 1'b1;
    end

    assign dp = 1'b1;
    soc #(.IMAGE("firmware_c.mem"), .UART_DIV(434)) system_soc (
        .clk(clk50), .reset(reset), .rx(rx), .tx(tx),
        .leds(leds), .seg(seg), .an(an), .led(), .halted()
    );
endmodule
