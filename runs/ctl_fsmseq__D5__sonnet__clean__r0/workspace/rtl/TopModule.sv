module TopModule (
    input  logic clk,
    input  logic reset,
    input  logic data,
    output logic start_shifting
);
  // Sequence 1011, first bit received is leftmost (1).
  typedef enum logic [2:0] {S0, S1, S10, S101, DONE} state_t;
  state_t state;

  always_ff @(posedge clk) begin
    if (reset) state <= S0;
    else begin
      case (state)
        S0:   state <= data ? S1 : S0;
        S1:   state <= data ? S1 : S10;
        S10:  state <= data ? S101 : S0;
        S101: state <= data ? DONE : S10;
        default: state <= DONE;
      endcase
    end
  end

  assign start_shifting = (state == DONE);
endmodule
