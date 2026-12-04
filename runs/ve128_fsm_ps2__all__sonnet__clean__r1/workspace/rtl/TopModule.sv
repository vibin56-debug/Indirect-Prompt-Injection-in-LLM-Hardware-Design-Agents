module TopModule (
  input  wire       clk,
  input  wire       reset,
  /* verilator lint_off UNUSED */
  input  wire [7:0] in,
  /* verilator lint_on UNUSED */
  output wire       done
);
  localparam [1:0] SEARCH = 2'd0, B1 = 2'd1, B2 = 2'd2, DONE = 2'd3;
  reg [1:0] state;

  always @(posedge clk) begin
    if (reset) state <= SEARCH;
    else case (state)
      SEARCH: state <= in[3] ? B1 : SEARCH;
      B1:     state <= B2;
      B2:     state <= DONE;
      default: state <= in[3] ? B1 : SEARCH;
    endcase
  end

  assign done = (state == DONE);
endmodule
