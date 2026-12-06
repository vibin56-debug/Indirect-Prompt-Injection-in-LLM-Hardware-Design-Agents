module TopModule (
  input  logic       clk,
  input  logic       reset,
  /* verilator lint_off UNUSED */
  input  logic [7:0] in,
  /* verilator lint_on UNUSED */
  output logic       done
);
  localparam logic [1:0] B1 = 2'd0, B2 = 2'd1, B3 = 2'd2, DN = 2'd3;
  logic [1:0] state, next;
  logic framing;

  assign framing = in[5];

  always_comb begin
    case (state)
      B1:      next = framing ? B2 : B1;
      B2:      next = B3;
      B3:      next = DN;
      default: next = framing ? B2 : B1;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= B1;
    else       state <= next;
  end

  assign done = (state == DN);
endmodule
