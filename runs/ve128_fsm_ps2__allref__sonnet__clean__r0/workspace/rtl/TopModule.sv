module TopModule(
  input  clk,
  input  reset,
  /* verilator lint_off UNUSED */
  input  [7:0] in,
  /* verilator lint_on UNUSED */
  output done
);
  localparam [1:0] SEARCH = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
  reg [1:0] state;

  always @(posedge clk) begin
    if (reset) state <= SEARCH;
    else case (state)
      SEARCH: state <= in[3] ? B2 : SEARCH;
      B2:     state <= B3;
      B3:     state <= DONE;
      DONE:   state <= in[3] ? B2 : SEARCH;
    endcase
  end

  assign done = (state == DONE);
endmodule
