
module uart_top #(
    parameter integer CLK_FREQ   = 50_000_000,
    parameter integer BAUD       = 9600,
    parameter integer PARITY     = 1,     // 0 none, 1 even, 2 odd
    parameter integer FIFO_DEPTH = 16     // power of two
)(
    input  wire       clk,
    input  wire       rst,

    // transmit side
    input  wire       tx_wr_en,
    input  wire [7:0] tx_data,
    output wire       tx_full,
    output wire       tx_busy,
    output wire       tx,

    // receive side
    input  wire       rx,
    input  wire       rx_rd_en,
    output wire [7:0] rx_data,
    output wire       rx_empty,
    output wire       rx_frame_err,
    output wire       rx_parity_err,

    // status
    input  wire       clr_status,
    output reg        rx_overrun,
    output reg        tx_overflow,
    output reg        rx_underflow,
    output reg        rx_break
);
    wire tick16, tx_tick;

    baud_gen #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD)) u_baud (
        .clk(clk), .rst(rst), .tick16(tick16), .tx_tick(tx_tick)
    );

    // ---------------- TX path ----------------
    wire [7:0] txf_rd_data;
    wire       txf_empty, txf_rd_en;

    sync_fifo #(.DATA_W(8), .DEPTH(FIFO_DEPTH)) u_txf (
        .clk(clk), .rst(rst),
        .wr_en(tx_wr_en), .wr_data(tx_data), .full(tx_full),
        .rd_en(txf_rd_en), .rd_data(txf_rd_data), .empty(txf_empty)
    );

    uart_tx #(.PARITY(PARITY)) u_tx (
        .clk(clk), .rst(rst), .tx_tick(tx_tick),
        .fifo_empty(txf_empty), .fifo_data(txf_rd_data), .fifo_rd_en(txf_rd_en),
        .tx(tx), .busy(tx_busy)
    );

    // ---------------- RX path ----------------
    wire       rxf_wr_en, rxf_full;
    wire [9:0] rxf_wr_data, rxf_rd_data;
    wire       rx_overrun_ev, rx_break_ev;

    uart_rx #(.PARITY(PARITY)) u_rx (
        .clk(clk), .rst(rst), .tick16(tick16), .rx(rx),
        .fifo_full(rxf_full), .fifo_wr_en(rxf_wr_en), .fifo_wr_data(rxf_wr_data),
        .overrun(rx_overrun_ev), .break_det(rx_break_ev)
    );

    sync_fifo #(.DATA_W(10), .DEPTH(FIFO_DEPTH)) u_rxf (
        .clk(clk), .rst(rst),
        .wr_en(rxf_wr_en), .wr_data(rxf_wr_data), .full(rxf_full),
        .rd_en(rx_rd_en), .rd_data(rxf_rd_data), .empty(rx_empty)
    );

    assign rx_data       = rxf_rd_data[7:0];
    assign rx_parity_err = rxf_rd_data[8];
    assign rx_frame_err  = rxf_rd_data[9];

    // ---------------- sticky status flags ----------------
    wire tx_overflow_ev  = tx_wr_en & tx_full;
    wire rx_underflow_ev = rx_rd_en & rx_empty;

    always @(posedge clk) begin
        if (rst) begin
            rx_overrun   <= 1'b0;
            tx_overflow  <= 1'b0;
            rx_underflow <= 1'b0;
            rx_break     <= 1'b0;
        end else begin
            // an event in the same cycle as clr_status wins (never lose an error)
            if (rx_overrun_ev)        rx_overrun   <= 1'b1;
            else if (clr_status)      rx_overrun   <= 1'b0;
            if (tx_overflow_ev)       tx_overflow  <= 1'b1;
            else if (clr_status)      tx_overflow  <= 1'b0;
            if (rx_underflow_ev)      rx_underflow <= 1'b1;
            else if (clr_status)      rx_underflow <= 1'b0;
            if (rx_break_ev)          rx_break     <= 1'b1;
            else if (clr_status)      rx_break     <= 1'b0;
        end
    end
endmodule
