module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [7:0]  in,
  output logic [23:0] out_bytes,
  output logic        done
);
  localparam [1:0] SEARCH = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
  logic [1:0] state, next;

  always_comb begin
    case (state)
      SEARCH:  next = in[3] ? B2 : SEARCH;
      B2:      next = B3;
      B3:      next = DONE;
      default: next = in[3] ? B2 : SEARCH;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= SEARCH;
    else       state <= next;
  end

  // Shift register: after byte 3 it holds the three message bytes.
  always_ff @(posedge clk)
    out_bytes <= {out_bytes[15:0], in};

  assign done = (state == DONE);
endmodule
