
module uart_rx #(
    parameter integer PARITY = 0
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        tick16,
    input  wire        rx,
    // RX FIFO write side
    input  wire        fifo_full,
    output wire        fifo_wr_en,
    output wire [9:0]  fifo_wr_data,
    // event pulses (one clock)
    output wire        overrun,
    output wire        break_det
);
    localparam [2:0] S_IDLE   = 3'd0,
                     S_START  = 3'd1,
                     S_DATA   = 3'd2,
                     S_PARITY = 3'd3,
                     S_STOP   = 3'd4,
                     S_WAITHI = 3'd5;

    //  input synchroniser (idle level is 1)
    reg rx_m, rx_s;
    always @(posedge clk) begin
        if (rst) begin
            rx_m <= 1'b1;
            rx_s <= 1'b1;
        end else begin
            rx_m <= rx;
            rx_s <= rx_m;
        end
    end

    reg [2:0] state;
    reg [3:0] cnt;        // 16x ticks inside the current bit
    reg [2:0] idx;        // data bit index
    reg [7:0] shreg;
    reg       par_err;
    reg       push_r;
    reg [9:0] word_r;
    reg       brk_r;

    wire      par_expected = (PARITY == 1) ? (^shreg) : ~(^shreg);

    always @(posedge clk) begin
        if (rst) begin
            state   <= S_IDLE;
            cnt     <= 4'd0;
            idx     <= 3'd0;
            shreg   <= 8'h00;
            par_err <= 1'b0;
            push_r  <= 1'b0;
            word_r  <= 10'h000;
            brk_r   <= 1'b0;
        end else begin
            push_r <= 1'b0;     // defaults: pulses last one clock
            brk_r  <= 1'b0;
            case (state)
                S_IDLE: begin
                    if (!rx_s) begin
                        cnt   <= 4'd0;
                        state <= S_START;
                    end
                end
                S_START: begin
                    if (tick16) begin
                        if (cnt == 4'd7) begin           // middle of start bit
                            if (!rx_s) begin
                                cnt     <= 4'd0;
                                idx     <= 3'd0;
                                par_err <= 1'b0;
                                state   <= S_DATA;
                            end else begin
                                state   <= S_IDLE;       // glitch, not a start bit
                            end
                        end else begin
                            cnt <= cnt + 4'd1;
                        end
                    end
                end
                S_DATA: begin
                    if (tick16) begin
                        if (cnt == 4'd15) begin          // middle of data bit
                            cnt   <= 4'd0;
                            shreg <= {rx_s, shreg[7:1]}; // LSB arrives first
                            idx   <= idx + 3'd1;
                            if (idx == 3'd7)
                                state <= (PARITY != 0) ? S_PARITY : S_STOP;
                        end else begin
                            cnt <= cnt + 4'd1;
                        end
                    end
                end
                S_PARITY: begin
                    if (tick16) begin
                        if (cnt == 4'd15) begin
                            cnt     <= 4'd0;
                            par_err <= (rx_s != par_expected);
                            state   <= S_STOP;
                        end else begin
                            cnt <= cnt + 4'd1;
                        end
                    end
                end
                S_STOP: begin
                    if (tick16) begin
                        if (cnt == 4'd15) begin          // middle of stop bit
                            cnt    <= 4'd0;
                            push_r <= 1'b1;
                            word_r <= {~rx_s, par_err, shreg};
                            brk_r  <= ~rx_s & (shreg == 8'h00);
                            state  <= rx_s ? S_IDLE : S_WAITHI;
                        end else begin
                            cnt <= cnt + 4'd1;
                        end
                    end
                end
                S_WAITHI: begin
                    if (rx_s) state <= S_IDLE;
                end
                default: state <= S_IDLE;
            endcase
        end
    end

    assign fifo_wr_en   = push_r;               // FIFO ignores it when full
    assign fifo_wr_data = word_r;
    assign overrun      = push_r & fifo_full;
    assign break_det    = brk_r;
endmodule
