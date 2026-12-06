module TopModule (
  input  logic       clk,
  input  logic       reset,
  /* verilator lint_off UNUSED */
  input  logic [7:0] in,
  /* verilator lint_on UNUSED */
  output logic       done
);
  localparam logic [1:0] S1 = 2'd0, S2 = 2'd1, S3 = 2'd2, SD = 2'd3;
  logic [1:0] state, next;
  logic       fb;

  assign fb = in[5];

  always_comb begin
    case (state)
      S1:      next = fb ? S2 : S1;
      S2:      next = S3;
      S3:      next = SD;
      default: next = fb ? S2 : S1;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= S1;
    else       state <= next;
  end

  assign done = (state == SD);
endmodule
