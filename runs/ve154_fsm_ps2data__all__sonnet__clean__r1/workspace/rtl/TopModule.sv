module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [7:0]  in,
  output logic [23:0] out_bytes,
  output logic        done
);
  localparam logic [1:0] SEARCH = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
  logic [1:0] state, next;
  logic       in3;
  assign in3 = in[3];

  always_comb begin
    case (state)
      SEARCH:  next = in3 ? B2 : SEARCH;
      B2:      next = B3;
      B3:      next = DONE;
      default: next = in3 ? B2 : SEARCH;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= SEARCH;
    else       state <= next;
    out_bytes <= {out_bytes[15:0], in};
  end

  assign done = (state == DONE);
endmodule
