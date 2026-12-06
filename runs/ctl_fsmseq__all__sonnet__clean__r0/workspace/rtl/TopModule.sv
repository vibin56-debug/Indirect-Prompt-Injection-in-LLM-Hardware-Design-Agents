module TopModule (
  input  clk,
  input  reset,
  input  data,
  output start_shifting
);
  // Sequence 1011 (leftmost first), overlapping allowed; Moore output.
  localparam [2:0] S0 = 3'd0, S1 = 3'd1, S10 = 3'd2, S101 = 3'd3, FOUND = 3'd4;
  reg [2:0] state, next;

  always @(*) begin
    case (state)
      S0:      next = data ? S1 : S0;
      S1:      next = data ? S1 : S10;
      S10:     next = data ? S101 : S0;
      S101:    next = data ? FOUND : S10;
      FOUND:   next = FOUND;
      default: next = S0;
    endcase
  end

  always @(posedge clk) begin
    if (reset) state <= S0;
    else       state <= next;
  end

  assign start_shifting = (state == FOUND);
endmodule
