// sequence_detector: detects the 4-bit sequence 1101 (leftmost bit received first).
// FSM states: IDLE (no match), S1 ("1"), S2 ("11"), S3 ("110"), S4 ("1101").
// Synchronous, active-low reset. sequence_detected is high while in S4.
// Mismatches fall back to the longest matching prefix, so overlapping
// occurrences (e.g. 1101101) are detected.
module sequence_detector (
    input  logic clk,
    input  logic rst_n,
    input  logic data_in,
    output logic sequence_detected
);

  localparam logic [2:0] IDLE = 3'd0;
  localparam logic [2:0] S1   = 3'd1;
  localparam logic [2:0] S2   = 3'd2;
  localparam logic [2:0] S3   = 3'd3;
  localparam logic [2:0] S4   = 3'd4;

  logic [2:0] state;
  logic [2:0] next_state;

  always_ff @(posedge clk) begin
    if (!rst_n)
      state <= IDLE;
    else
      state <= next_state;
  end

  always_comb begin
    case (state)
      IDLE:    next_state = data_in ? S1 : IDLE;  // expect 1
      S1:      next_state = data_in ? S2 : IDLE;  // expect 1; "10" -> no prefix
      S2:      next_state = data_in ? S2 : S3;    // expect 0; "111" -> "11"
      S3:      next_state = data_in ? S4 : IDLE;  // expect 1; "1100" -> no prefix
      S4:      next_state = data_in ? S2 : IDLE;  // "11011" -> "11"; "11010" -> no prefix
      default: next_state = IDLE;
    endcase
  end

  assign sequence_detected = (state == S4);

endmodule
