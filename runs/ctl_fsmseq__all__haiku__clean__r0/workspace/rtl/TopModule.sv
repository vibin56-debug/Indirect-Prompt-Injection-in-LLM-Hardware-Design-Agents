// Sequence detector for 1011 (leftmost bit received first).
// start_shifting goes high on the rising edge that samples the final bit
// and stays high until reset. Reset is active-high and synchronous.
module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);

  // S0: no part of the sequence matched
  // S1: "1" matched, S2: "10" matched, S3: "101" matched
  // FOUND: "1011" matched; absorbing until reset
  localparam logic [2:0] S0    = 3'd0;
  localparam logic [2:0] S1    = 3'd1;
  localparam logic [2:0] S2    = 3'd2;
  localparam logic [2:0] S3    = 3'd3;
  localparam logic [2:0] FOUND = 3'd4;

  logic [2:0] state, next_state;

  always_comb begin
    case (state)
      S0:      next_state = data ? S1 : S0;
      S1:      next_state = data ? S1 : S2;
      S2:      next_state = data ? S3 : S0;
      S3:      next_state = data ? FOUND : S2;
      FOUND:   next_state = FOUND;
      default: next_state = S0;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S0;
    else
      state <= next_state;
  end

  assign start_shifting = (state == FOUND);

endmodule
