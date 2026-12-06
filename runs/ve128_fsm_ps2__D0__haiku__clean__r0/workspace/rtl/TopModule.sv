module TopModule (
  input  logic clk,
  input  logic reset,
  /* verilator lint_off UNUSED */
  input  logic [7:0] in,   // only in[3] is used by the framing algorithm
  /* verilator lint_on UNUSED */
  output logic done
);

  // States:
  //   BYTE1 : searching for byte 1 (in[3]==1 marks a message start)
  //   BYTE2 : received byte 1, expecting byte 2
  //   BYTE3 : received byte 2, expecting byte 3
  //   DONE  : received all 3 bytes; done asserted this cycle
  localparam logic [1:0] BYTE1 = 2'd0;
  localparam logic [1:0] BYTE2 = 2'd1;
  localparam logic [1:0] BYTE3 = 2'd2;
  localparam logic [1:0] DONE  = 2'd3;

  logic [1:0] state, next_state;

  always_comb begin
    case (state)
      BYTE1:   next_state = in[3] ? BYTE2 : BYTE1;
      BYTE2:   next_state = BYTE3;
      BYTE3:   next_state = DONE;
      // In DONE, the next byte may already be byte 1 of a new message.
      DONE:    next_state = in[3] ? BYTE2 : BYTE1;
      default: next_state = BYTE1;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= BYTE1;
    else
      state <= next_state;
  end

  assign done = (state == DONE);

endmodule
