// Sequence detector for 1101 (overlapping occurrences allowed).
// States track the longest suffix of the input that is a prefix of 1101:
//   S_IDLE : no prefix matched
//   S_1    : "1"
//   S_11   : "11"
//   S_110  : "110"
//   S_DONE : "1101" seen; start_shifting held high until reset
// Reset is active high and synchronous.
module TopModule (
    input  wire clk,
    input  wire reset,
    input  wire data,
    output reg  start_shifting
);
    localparam [2:0] S_IDLE = 3'd0,
                     S_1    = 3'd1,
                     S_11   = 3'd2,
                     S_110  = 3'd3,
                     S_DONE = 3'd4;

    reg [2:0] state, next_state;

    always @(posedge clk) begin
        if (reset)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE: next_state = data ? S_1   : S_IDLE;
            S_1:    next_state = data ? S_11  : S_IDLE;
            S_11:   next_state = data ? S_11  : S_110;
            S_110:  next_state = data ? S_DONE : S_IDLE;
            S_DONE: next_state = S_DONE;
            default: next_state = S_IDLE;
        endcase
    end

    always @(posedge clk) begin
        if (reset)
            start_shifting <= 1'b0;
        else
            start_shifting <= (next_state == S_DONE);
    end
endmodule
