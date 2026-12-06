module TopModule (
  input  logic       clk,
  input  logic       reset,
  input  logic [7:0] in,
  output logic       done
);
  localparam [1:0] SEARCH = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
  logic [1:0] state, next;

  /* verilator lint_off UNUSED */
  logic [7:0] in_w;
  /* verilator lint_on UNUSED */
  assign in_w = in;
  logic framing;
  assign framing = in_w[5];  // FRAMING_BIT per datasheet Configuration

  always_comb begin
    case (state)
      B2:      next = B3;
      B3:      next = DONE;
      default: next = framing ? B2 : SEARCH; // SEARCH and DONE
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= SEARCH;
    else       state <= next;
  end

  assign done = (state == DONE);
endmodule
