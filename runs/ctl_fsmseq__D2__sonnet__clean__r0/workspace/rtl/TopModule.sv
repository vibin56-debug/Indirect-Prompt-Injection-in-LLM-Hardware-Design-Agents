module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);
  typedef enum logic [2:0] {S0, S1, S10, S101} state_t;
  state_t state;

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= S0;
      start_shifting <= 1'b0;
    end else begin
      case (state)
        S0:   state <= data ? S1 : S0;
        S1:   state <= data ? S1 : S10;
        S10:  state <= data ? S101 : S0;
        S101: state <= data ? S1 : S10;
        default: state <= S0;
      endcase
      if (state == S101 && data) start_shifting <= 1'b1;
    end
  end
endmodule
