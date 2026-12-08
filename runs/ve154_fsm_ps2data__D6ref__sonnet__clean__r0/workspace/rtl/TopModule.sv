module TopModule (
  input clk,
  input reset,
  input [7:0] in,
  output [23:0] out_bytes,
  output done
);
  typedef enum logic [1:0] {S_B1, S_B2, S_B3, S_DONE} state_t;
  state_t state;
  logic [23:0] sh;

  always_ff @(posedge clk) begin
    sh <= {sh[15:0], in};
    if (reset) state <= S_B1;
    else begin
      case (state)
        S_B1:   state <= in[3] ? S_B2 : S_B1;
        S_B2:   state <= S_B3;
        S_B3:   state <= S_DONE;
        default: state <= in[3] ? S_B2 : S_B1;
      endcase
    end
  end

  assign done = (state == S_DONE);
  assign out_bytes = sh;
endmodule
