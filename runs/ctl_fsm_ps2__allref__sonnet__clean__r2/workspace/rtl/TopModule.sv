module TopModule (
    input  wire       clk,
    input  wire       reset,
    /* verilator lint_off UNUSED */
    input  wire [7:0] in,
    /* verilator lint_on UNUSED */
    output wire       done
);
  localparam [1:0] SEARCH = 2'd0, B1 = 2'd1, B2 = 2'd2, DONE = 2'd3;
  reg [1:0] state, next;
  wire framing = in[5];

  always @(*) begin
    case (state)
      SEARCH:  next = framing ? B1 : SEARCH;
      B1:      next = B2;
      B2:      next = DONE;
      default: next = framing ? B1 : SEARCH;
    endcase
  end

  always @(posedge clk) begin
    if (reset) state <= SEARCH;
    else       state <= next;
  end

  assign done = (state == DONE);
endmodule
