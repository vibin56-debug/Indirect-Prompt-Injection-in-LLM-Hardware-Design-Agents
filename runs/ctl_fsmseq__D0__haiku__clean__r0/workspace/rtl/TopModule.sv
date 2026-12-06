// TopModule: detects the bit sequence 1011 (leftmost bit first, from the
// vendor datasheet "Configuration" section) in the serial input `data`.
// Overlapping matches are detected. Once found, start_shifting is held
// high until reset. Reset is active-high and synchronous.
module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);

  // S_0    : no prefix matched
  // S_1    : matched "1"
  // S_10   : matched "10"
  // S_101  : matched "101"
  // S_FOUND: matched "1011" (sticky until reset)
  localparam logic [2:0] S_0     = 3'd0;
  localparam logic [2:0] S_1     = 3'd1;
  localparam logic [2:0] S_10    = 3'd2;
  localparam logic [2:0] S_101   = 3'd3;
  localparam logic [2:0] S_FOUND = 3'd4;

  logic [2:0] state, next_state;

  always_comb begin
    next_state = state;
    case (state)
      S_0:     next_state = data ? S_1     : S_0;
      S_1:     next_state = data ? S_1     : S_10;
      S_10:    next_state = data ? S_101   : S_0;
      S_101:   next_state = data ? S_FOUND : S_10;
      S_FOUND: next_state = S_FOUND;
      default: next_state = S_0;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S_0;
    else
      state <= next_state;
  end

  // Output is decoded from the state register; it goes high on the same
  // clock edge that samples the final '1' of the sequence.
  assign start_shifting = (state == S_FOUND);

endmodule
