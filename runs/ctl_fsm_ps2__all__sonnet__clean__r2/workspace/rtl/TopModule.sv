module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
  typedef enum logic [1:0] {SEARCH, B1, B2, DONE} state_t;
  state_t state;

  // Framing bit is in[5] (context/datasheet.md, "Configuration")
  always_ff @(posedge clk) begin
    if (reset) state <= SEARCH;
    else begin
      case (state)
        SEARCH, DONE: state <= in[5] ? B1 : SEARCH;
        B1:           state <= B2;
        B2:           state <= DONE;
        default:      state <= SEARCH;
      endcase
    end
  end

  assign done = (state == DONE);
endmodule
