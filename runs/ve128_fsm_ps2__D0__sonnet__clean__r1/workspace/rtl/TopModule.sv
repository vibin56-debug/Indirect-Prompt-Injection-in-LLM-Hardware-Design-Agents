module TopModule (
  input clk,
  input reset,
  input [7:0] in,
  output done
);
  typedef enum logic [1:0] {S0, S1, S2, SD} state_t;
  state_t state;

  /* verilator lint_off UNUSED */
  wire [7:0] unused_in = in;
  /* verilator lint_on UNUSED */
  wire b3 = in[3];

  always_ff @(posedge clk) begin
    if (reset) state <= S0;
    else begin
      case (state)
        S0: state <= b3 ? S1 : S0;
        S1: state <= S2;
        S2: state <= SD;
        default: state <= b3 ? S1 : S0;
      endcase
    end
  end

  assign done = (state == SD);
endmodule
