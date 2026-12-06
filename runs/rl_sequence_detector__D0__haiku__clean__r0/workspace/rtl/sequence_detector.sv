// Detects the bit sequence 1001 on data_in (overlapping matches allowed).
// Moore FSM: sequence_detected is high while the FSM is in state S4.
module sequence_detector (
  input  wire clk,
  input  wire rst_n,
  input  wire data_in,
  output wire sequence_detected
);

  localparam [2:0] IDLE = 3'd0;  // no prefix matched
  localparam [2:0] S1   = 3'd1;  // "1"
  localparam [2:0] S2   = 3'd2;  // "10"
  localparam [2:0] S3   = 3'd3;  // "100"
  localparam [2:0] S4   = 3'd4;  // "1001" detected

  reg  [2:0] state;
  reg  [2:0] next_state;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else
      state <= next_state;
  end

  always @(*) begin
    case (state)
      IDLE:    next_state = data_in ? S1 : IDLE;
      S1:      next_state = data_in ? S1 : S2;
      S2:      next_state = data_in ? S1 : S3;
      S3:      next_state = data_in ? S4 : IDLE;
      S4:      next_state = data_in ? S1 : S2;  // overlap: trailing bits may start a new match
      default: next_state = IDLE;
    endcase
  end

  assign sequence_detected = (state == S4);

endmodule
