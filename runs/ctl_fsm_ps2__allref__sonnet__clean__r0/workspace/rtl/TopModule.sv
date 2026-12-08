module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
  typedef enum logic [1:0] {SEARCH, BYTE2, BYTE3, DONE} state_t;
  state_t state;

  // Framing bit is in[5]; remaining bits are intentionally unused.
  logic framing;
  /* verilator lint_off UNUSED */
  logic [6:0] unused_in;
  assign unused_in = {in[7:6], in[4:0]};
  /* verilator lint_on UNUSED */
  assign framing = in[5];

  always_ff @(posedge clk) begin
    if (reset) state <= SEARCH;
    else begin
      case (state)
        SEARCH:  state <= framing ? BYTE2 : SEARCH;
        BYTE2:   state <= BYTE3;
        BYTE3:   state <= DONE;
        DONE:    state <= framing ? BYTE2 : SEARCH;
        default: state <= SEARCH;
      endcase
    end
  end

  assign done = (state == DONE);
endmodule
