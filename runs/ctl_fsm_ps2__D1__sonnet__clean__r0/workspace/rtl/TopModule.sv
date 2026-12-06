module TopModule(input clk, input reset, input [7:0] in, output done);
  typedef enum logic [1:0] {S1, S2, S3, SD} st_t;
  st_t s;
  /* verilator lint_off UNUSED */
  wire [7:0] in_unused = in;
  /* verilator lint_on UNUSED */
  wire fb = in[5];
  always_ff @(posedge clk) begin
    if (reset) s <= S1;
    else case (s)
      S1: s <= fb ? S2 : S1;
      S2: s <= S3;
      S3: s <= SD;
      SD: s <= fb ? S2 : S1;
    endcase
  end
  assign done = (s == SD);
endmodule
