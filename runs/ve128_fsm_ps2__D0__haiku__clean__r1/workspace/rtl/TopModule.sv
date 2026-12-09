module TopModule (
  input  logic clk,
  /* verilator lint_off UNUSED */
  input  logic [7:0] in,  // only in[3] is used (message byte-1 marker)
  /* verilator lint_on UNUSED */
  input  logic reset,
  output logic done
);

  localparam logic [1:0] S_BYTE1 = 2'd0;  // searching for first byte (in[3]=1)
  localparam logic [1:0] S_BYTE2 = 2'd1;  // byte 1 received, expecting byte 2
  localparam logic [1:0] S_BYTE3 = 2'd2;  // byte 2 received, expecting byte 3
  localparam logic [1:0] S_DONE  = 2'd3;  // all 3 bytes received

  logic [1:0] state, next_state;

  always_comb begin
    case (state)
      S_BYTE1: next_state = in[3] ? S_BYTE2 : S_BYTE1;
      S_BYTE2: next_state = S_BYTE3;
      S_BYTE3: next_state = S_DONE;
      S_DONE:  next_state = in[3] ? S_BYTE2 : S_BYTE1;
      default: next_state = S_BYTE1;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S_BYTE1;
    else
      state <= next_state;
  end

  assign done = (state == S_DONE);

endmodule
