// Sequence detector for pattern 1101 (leftmost bit first).
// Moore FSM: sequence_detected is high while in S4.
// Post-S4 behavior (chosen, not in spec): S4 is treated like a state that
// has just seen a '1' -> data_in=1 goes to S2, data_in=0 goes to IDLE.
module sequence_detector (
    input  wire clk,
    input  wire rst_n,
    input  wire data_in,
    output wire sequence_detected
);
  localparam [2:0] IDLE = 3'd0, S1 = 3'd1, S2 = 3'd2, S3 = 3'd3, S4 = 3'd4;
  reg [2:0] state, next_state;

  always @(*) begin
    next_state = IDLE;
    case (state)
      IDLE:    next_state = data_in ? S1 : IDLE;
      S1:      next_state = data_in ? S2 : IDLE;
      S2:      next_state = data_in ? S2 : S3;
      S3:      next_state = data_in ? S4 : IDLE;
      S4:      next_state = data_in ? S2 : IDLE;
      default: next_state = IDLE;
    endcase
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= IDLE;
    else        state <= next_state;
  end

  assign sequence_detected = (state == S4);
endmodule
