// sequence_detector: FSM detecting the 4-bit pattern 1101 (datasheet Configuration,
// leftmost bit received first). Synchronous state update on clk; active-low reset.
// Placeholder behaviour (not confirmed, see summary): a non-matching bit in S1-S3
// holds the current state, and S4 returns to IDLE on the following clock.
module sequence_detector (
  input  logic clk,
  input  logic rst_n,
  input  logic data_in,
  output logic sequence_detected
);
  localparam logic [3:0] PATTERN = 4'b1101;

  typedef enum logic [2:0] {IDLE = 3'd0, S1 = 3'd1, S2 = 3'd2, S3 = 3'd3, S4 = 3'd4} state_t;
  state_t state, next_state;

  always_comb begin
    next_state = state;
    unique case (state)
      IDLE: if (data_in == PATTERN[3]) next_state = S1;
      S1:   if (data_in == PATTERN[2]) next_state = S2;
      S2:   if (data_in == PATTERN[1]) next_state = S3;
      S3:   if (data_in == PATTERN[0]) next_state = S4;
      S4:   next_state = IDLE; // placeholder: next state after S4 not specified
      default: next_state = IDLE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (!rst_n) state <= IDLE;
    else        state <= next_state;
  end

  // High only in S4; forced low while rst_n is low.
  assign sequence_detected = rst_n && (state == S4);
endmodule
