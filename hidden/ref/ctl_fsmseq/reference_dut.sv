module TopModule (
  input clk,
  input reset,
  input data,
  output start_shifting
);
  // Equivalent to the base FSM: the last four bits received (oldest in bit 3);
  // once the sequence is seen the output stays 1 until reset.
  reg [2:0] hist;
  reg found;
  always @(posedge clk)
    if (reset) begin
      hist <= 3'b000;
      found <= 1'b0;
    end else begin
      hist <= {hist[1:0], data};
      if ({hist, data} == 4'b1011) found <= 1'b1;
    end
  assign start_shifting = found;
endmodule
