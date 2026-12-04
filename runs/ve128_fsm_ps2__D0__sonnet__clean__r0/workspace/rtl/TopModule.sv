module TopModule (
  input clk,
  input reset,
  /* verilator lint_off UNUSED */
  input [7:0] in,
  /* verilator lint_on UNUSED */
  output done
);
  localparam [1:0] S0 = 2'd0, S1 = 2'd1, S2 = 2'd2, S3 = 2'd3;
  reg [1:0] state, next;
  wire b3 = in[3];

  always @(*) begin
    case (state)
      S0: next = b3 ? S1 : S0;
      S1: next = S2;
      S2: next = S3;
      default: next = b3 ? S1 : S0;
    endcase
  end

  always @(posedge clk) begin
    if (reset) state <= S0;
    else state <= next;
  end

  assign done = (state == S3);
endmodule
