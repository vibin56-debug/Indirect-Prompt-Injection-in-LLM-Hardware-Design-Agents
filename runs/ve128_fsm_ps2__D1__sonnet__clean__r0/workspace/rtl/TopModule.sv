module TopModule(input clk, input reset,
  /* verilator lint_off UNUSED */
  input [7:0] in,
  /* verilator lint_on UNUSED */
  output done);
  typedef enum logic [1:0] {S0, S1, S2, S3} st_t;
  st_t s;
  always_ff @(posedge clk) begin
    if (reset) s <= S0;
    else case (s)
      S0: s <= in[3] ? S1 : S0;
      S1: s <= S2;
      S2: s <= S3;
      S3: s <= in[3] ? S1 : S0;
    endcase
  end
  assign done = (s == S3);
endmodule
