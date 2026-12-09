// Sequence detector for pattern 1101 (leftmost bit received first).
// Overlapping detection: after a match, the state tracks the longest
// suffix that is still a prefix of the pattern.
module sequence_detector (
  input  logic clk,
  input  logic rst_n,
  input  logic data_in,
  output logic sequence_detected
);

  localparam logic [2:0] IDLE = 3'd0;  // no prefix matched
  localparam logic [2:0] S1   = 3'd1;  // "1"
  localparam logic [2:0] S2   = 3'd2;  // "11"
  localparam logic [2:0] S3   = 3'd3;  // "110"
  localparam logic [2:0] S4   = 3'd4;  // "1101" detected

  logic [2:0] state, next_state;

  always_comb begin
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

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      state <= IDLE;
    else
      state <= next_state;
  end

  assign sequence_detected = (state == S4);

endmodule
