// Serial byte receiver FSM: 1 start bit (0), 8 data bits LSB first, 1 stop bit (1).
module TopModule (
    input  wire       clk,
    input  wire       in,
    input  wire       reset,
    output reg  [7:0] out_byte,
    output reg        done
);

    localparam [1:0] S_IDLE = 2'd0,  // waiting for start bit
                     S_DATA = 2'd1,  // receiving 8 data bits
                     S_STOP = 2'd2,  // checking stop bit
                     S_WAIT = 2'd3;  // bad stop bit: wait for line to return to 1

    reg [1:0] state;
    reg [2:0] bit_cnt;

    always @(posedge clk) begin
        if (reset) begin
            state    <= S_IDLE;
            bit_cnt  <= 3'd0;
            out_byte <= 8'd0;
            done     <= 1'b0;
        end else begin
            done <= 1'b0;
            case (state)
                S_IDLE: begin
                    if (in == 1'b0) begin
                        bit_cnt <= 3'd0;
                        state   <= S_DATA;
                    end
                end

                S_DATA: begin
                    // LSB first: shift new bit into MSB; after 8 shifts bit 0 holds first bit.
                    out_byte <= {in, out_byte[7:1]};
                    if (bit_cnt == 3'd7) begin
                        state <= S_STOP;
                    end
                    bit_cnt <= bit_cnt + 3'd1;
                end

                S_STOP: begin
                    if (in == 1'b1) begin
                        done  <= 1'b1;
                        state <= S_IDLE;
                    end else begin
                        state <= S_WAIT;
                    end
                end

                S_WAIT: begin
                    if (in == 1'b1)
                        state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
