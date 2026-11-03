
module uart_tx #(
    parameter integer PARITY = 0
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       tx_tick,
    // TX FIFO read side (first-word-fall-through)
    input  wire       fifo_empty,
    input  wire [7:0] fifo_data,
    output wire       fifo_rd_en,
    // serial side
    output reg        tx,
    output wire       busy
);
    localparam [2:0] S_IDLE   = 3'd0,
                     S_START  = 3'd1,
                     S_DATA   = 3'd2,
                     S_PARITY = 3'd3,
                     S_STOP   = 3'd4;

    reg [2:0] state;
    reg [7:0] shreg;
    reg [2:0] idx;
    reg       par_bit;

    // pop the FIFO exactly in the cycle we capture its head word
    assign fifo_rd_en = (state == S_IDLE) && !fifo_empty;
    // busy: a frame is in flight OR bytes are still queued
    assign busy       = (state != S_IDLE) || !fifo_empty;

    always @(posedge clk) begin
        if (rst) begin
            state   <= S_IDLE;
            tx      <= 1'b1;
            shreg   <= 8'h00;
            idx     <= 3'd0;
            par_bit <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    if (!fifo_empty) begin
                        shreg   <= fifo_data;
                        par_bit <= (PARITY == 1) ? (^fifo_data) : ~(^fifo_data);
                        state   <= S_START;
                    end
                end
                S_START: begin
                    if (tx_tick) begin
                        tx    <= 1'b0;
                        idx   <= 3'd0;
                        state <= S_DATA;
                    end
                end
                S_DATA: begin
                    if (tx_tick) begin
                        tx    <= shreg[0];
                        shreg <= {1'b0, shreg[7:1]};
                        idx   <= idx + 3'd1;
                        if (idx == 3'd7)
                            state <= (PARITY != 0) ? S_PARITY : S_STOP;
                    end
                end
                S_PARITY: begin
                    if (tx_tick) begin
                        tx    <= par_bit;
                        state <= S_STOP;
                    end
                end
                S_STOP: begin
                    if (tx_tick) begin
                        tx    <= 1'b1;
                        state <= S_IDLE;
                    end
                end
                default: begin
                    state <= S_IDLE;
                    tx    <= 1'b1;
                end
            endcase
        end
    end
endmodule
