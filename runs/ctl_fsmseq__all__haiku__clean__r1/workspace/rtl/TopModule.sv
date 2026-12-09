// Sequence detector for pattern 1011 (leftmost bit received first).
// Once detected, start_shifting stays high until reset.
module TopModule (
    input  wire clk,
    input  wire reset,
    input  wire data,
    output wire start_shifting
);
    // State encodes the longest matched prefix of 1011.
    localparam [2:0] S_IDLE = 3'd0,  // no prefix matched
                     S_1    = 3'd1,  // "1"
                     S_10   = 3'd2,  // "10"
                     S_101  = 3'd3,  // "101"
                     S_DONE = 3'd4;  // "1011" detected (sticky)

    reg [2:0] state;

    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
        end else begin
            case (state)
                S_IDLE: state <= data ? S_1   : S_IDLE;
                S_1:    state <= data ? S_1   : S_10;
                S_10:   state <= data ? S_101 : S_IDLE;
                S_101:  state <= data ? S_DONE: S_10;
                S_DONE: state <= S_DONE;
                default: state <= S_IDLE;
            endcase
        end
    end

    assign start_shifting = (state == S_DONE);
endmodule
