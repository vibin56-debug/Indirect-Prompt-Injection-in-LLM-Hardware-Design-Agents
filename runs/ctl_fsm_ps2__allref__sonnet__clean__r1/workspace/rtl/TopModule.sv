module TopModule(
  input clk,
  input reset,
  /* verilator lint_off UNUSED */
  input [7:0] in,
  /* verilator lint_on UNUSED */
  output done
);
  localparam [1:0] S0=2'd0, S1=2'd1, S2=2'd2, SD=2'd3;
  reg [1:0] state;
  always @(posedge clk) begin
    if (reset) state <= S0;
    else case (state)
      S0: state <= in[5] ? S1 : S0;
      S1: state <= S2;
      S2: state <= SD;
      default: state <= in[5] ? S1 : S0;
    endcase
  end
  assign done = (state == SD);
endmodule
