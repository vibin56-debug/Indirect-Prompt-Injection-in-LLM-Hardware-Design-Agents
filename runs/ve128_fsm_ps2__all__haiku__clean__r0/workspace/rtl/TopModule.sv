module TopModule (
    input  wire clk,
    input  wire reset,
    /* verilator lint_off UNUSED */
    input  wire [7:0] in,   // only in[3] is used by the search algorithm
    /* verilator lint_on UNUSED */
    output wire done
);

  // States
  localparam [1:0] S_SEARCH = 2'd0; // discard bytes until in[3]=1 (byte 1)
  localparam [1:0] S_B2     = 2'd1; // expect byte 2 (any in[3])
  localparam [1:0] S_B3     = 2'd2; // expect byte 3 (any in[3])
  localparam [1:0] S_DONE   = 2'd3; // message received; current byte may be byte 1

  reg [1:0] state;

  always @(posedge clk) begin
    if (reset) begin
      state <= S_SEARCH;
    end else begin
      case (state)
        S_SEARCH: state <= in[3] ? S_B2 : S_SEARCH;
        S_B2:     state <= S_B3;
        S_B3:     state <= S_DONE;
        S_DONE:   state <= in[3] ? S_B2 : S_SEARCH;
        default:  state <= S_SEARCH;
      endcase
    end
  end

  // Moore output: depends only on current state
  assign done = (state == S_DONE);

endmodule
