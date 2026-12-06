module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);
  localparam logic [2:0] S0 = 3'd0, S1 = 3'd1, S10 = 3'd2, S101 = 3'd3, DONE = 3'd4;
  logic [2:0] state, nxt;

  always_comb begin
    case (state)
      S0:      nxt = data ? S1 : S0;
      S1:      nxt = data ? S1 : S10;
      S10:     nxt = data ? S101 : S0;
      S101:    nxt = data ? DONE : S10;
      default: nxt = DONE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= S0;
    else       state <= nxt;
  end

  assign start_shifting = (state == DONE);
endmodule
