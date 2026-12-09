// Sequence detector for 1011 (leftmost bit first), overlap allowed.
// Moore/registered output: start_shifting is high starting right after the
// clock edge that samples the final sequence bit, and stays high until reset.
module TopModule (
    input  logic clk,
    input  logic reset,  // active-high, synchronous
    input  logic data,
    output logic start_shifting
);
  localparam logic [2:0] S0 = 3'd0, S1 = 3'd1, S10 = 3'd2, S101 = 3'd3, DONE = 3'd4;
  logic [2:0] state, next;

  always_comb begin
    case (state)
      S0:      next = data ? S1   : S0;
      S1:      next = data ? S1   : S10;
      S10:     next = data ? S101 : S0;
      S101:    next = data ? DONE : S10;
      default: next = DONE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= S0;
    else       state <= next;
  end

  assign start_shifting = (state == DONE);
endmodule
