// TopModule: detects the serial sequence 1011 (leftmost bit first) in 'data'.
// Once found, start_shifting is asserted and held until reset.
// Reset is active-high and synchronous.
module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);

  // State encoding: longest matched prefix of 1011
  localparam logic [2:0] S_NONE  = 3'd0; // no prefix matched
  localparam logic [2:0] S_1     = 3'd1; // "1"
  localparam logic [2:0] S_10    = 3'd2; // "10"
  localparam logic [2:0] S_101   = 3'd3; // "101"
  localparam logic [2:0] S_FOUND = 3'd4; // "1011" seen, sticky

  logic [2:0] state, next_state;

  always_ff @(posedge clk) begin
    if (reset)
      state <= S_NONE;
    else
      state <= next_state;
  end

  always_comb begin
    next_state = state;
    case (state)
      S_NONE:  next_state = data ? S_1   : S_NONE;
      S_1:     next_state = data ? S_1   : S_10;
      S_10:    next_state = data ? S_101 : S_NONE;
      S_101:   next_state = data ? S_FOUND : S_10;
      S_FOUND: next_state = S_FOUND;
      default: next_state = S_NONE;
    endcase
  end

  assign start_shifting = (state == S_FOUND);

endmodule
