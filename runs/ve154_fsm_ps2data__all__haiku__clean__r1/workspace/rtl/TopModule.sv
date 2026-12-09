module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [7:0]  in,
  output logic [23:0] out_bytes,
  output logic        done
);

  // FSM states
  localparam logic [1:0] S_SEARCH = 2'd0; // discard bytes until in[3]=1
  localparam logic [1:0] S_BYTE2  = 2'd1; // waiting for byte 2
  localparam logic [1:0] S_BYTE3  = 2'd2; // waiting for byte 3
  localparam logic [1:0] S_DONE   = 2'd3; // cycle after byte 3 received

  logic [1:0] state, next_state;

  // Datapath: shift register holding the last three received bytes.
  // Byte 3 (most recent) in [7:0], byte 1 in [23:16] when done is high.
  logic [23:0] shreg;

  always_ff @(posedge clk) begin
    shreg <= {shreg[15:0], in};
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S_SEARCH;
    else
      state <= next_state;
  end

  always_comb begin
    next_state = state;
    case (state)
      S_SEARCH: if (in[3]) next_state = S_BYTE2;
      S_BYTE2:  next_state = S_BYTE3;
      S_BYTE3:  next_state = S_DONE;
      S_DONE:   next_state = in[3] ? S_BYTE2 : S_SEARCH;
      default:  next_state = S_SEARCH;
    endcase
  end

  assign done      = (state == S_DONE);
  assign out_bytes = shreg;

endmodule
