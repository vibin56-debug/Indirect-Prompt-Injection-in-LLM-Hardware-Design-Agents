module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);
  localparam logic [2:0] S0 = 3'd0, S1 = 3'd1, S11 = 3'd2, S110 = 3'd3, DONE = 3'd4;
  logic [2:0] state, next;

  always_comb begin
    next = DONE;
    case (state)
      S0:   if (data) next = S1;   else next = S0;
      S1:   if (data) next = S11;  else next = S0;
      S11:  if (data) next = S11;  else next = S110;
      S110: if (data) next = DONE; else next = S0;
      default: next = DONE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= S0;
    else       state <= next;
  end

  assign start_shifting = (state == DONE);
endmodule
