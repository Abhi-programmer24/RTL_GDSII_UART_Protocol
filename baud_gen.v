
module baud_gen #(
    parameter integer CLK_FREQ = 50_000_000,
    parameter integer BAUD     = 9600
)(
    input  wire clk,
    input  wire rst,        // synchronous, active high
    output reg  tick16,
    output wire tx_tick
);
    // rounded divider: 50 MHz / (9600*16) = 325.5 -> 326
    localparam integer DIV   = (CLK_FREQ + BAUD*8) / (BAUD*16);
    localparam integer CNT_W = (DIV > 1) ? $clog2(DIV) : 1;
    localparam [31:0]      LAST32 = DIV - 1;
    localparam [CNT_W-1:0] LAST   = LAST32[CNT_W-1:0];

    reg [CNT_W-1:0] cnt;
    reg [3:0]       sub;    // counts 16x ticks, 0..15

    always @(posedge clk) begin
        if (rst) begin
            cnt    <= {CNT_W{1'b0}};
            tick16 <= 1'b0;
        end else if (cnt == LAST) begin
            cnt    <= {CNT_W{1'b0}};
            tick16 <= 1'b1;
        end else begin
            cnt    <= cnt + 1'b1;
            tick16 <= 1'b0;
        end
    end

    always @(posedge clk) begin
        if (rst)         sub <= 4'd0;
        else if (tick16) sub <= sub + 4'd1;   // wraps 15 -> 0 by itself
    end

    assign tx_tick = tick16 & (sub == 4'd15);
endmodule
