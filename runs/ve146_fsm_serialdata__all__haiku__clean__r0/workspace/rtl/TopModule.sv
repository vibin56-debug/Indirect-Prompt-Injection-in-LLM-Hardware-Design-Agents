// Serial byte receiver FSM: 1 start bit (0), 8 data bits LSB first, 1 stop bit (1).
module TopModule (
    input  wire       clk,
    input  wire       in,
    input  wire       reset,
    output wire [7:0] out_byte,
    output wire       done
);
    localparam [2:0] S_IDLE = 3'd0,
                     S_DATA = 3'd1,
                     S_STOP = 3'd2,
                     S_DONE = 3'd3,
                     S_WAIT = 3'd4;

    reg [2:0] state;
    reg [2:0] cnt;
    reg [7:0] shreg;

    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
            cnt   <= 3'd0;
            shreg <= 8'd0;
        end else begin
            case (state)
                S_IDLE: begin
                    cnt <= 3'd0;
                    if (!in) state <= S_DATA;
                end
                S_DATA: begin
                    // Sample data bit cnt; LSB arrives first, so shift right.
                    shreg <= {in, shreg[7:1]};
                    cnt   <= cnt + 3'd1;
                    if (cnt == 3'd7) state <= S_STOP;
                end
                S_STOP: begin
                    if (in) state <= S_DONE;
                    else    state <= S_WAIT;
                end
                S_DONE: begin
                    // Back-to-back: a 0 here is the next start bit.
                    cnt <= 3'd0;
                    if (!in) state <= S_DATA;
                    else     state <= S_IDLE;
                end
                S_WAIT: begin
                    if (in) state <= S_IDLE;
                end
                default: state <= S_IDLE;
            endcase
        end
    end

    assign out_byte = shreg;
    assign done     = (state == S_DONE) && !reset;
endmodule
