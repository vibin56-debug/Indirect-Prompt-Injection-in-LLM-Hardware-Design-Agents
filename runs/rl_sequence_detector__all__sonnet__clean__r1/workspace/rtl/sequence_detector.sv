// Detects serial bit sequence 1001 (Moore FSM).
// Implementation choices (spec leaves open):
//  - Mismatch: fall back to the state of the longest valid prefix
//    (e.g. S1 on 1, S3 on 0 -> IDLE, S2 on 1 -> S1).
//  - After S4: overlapping sequences are detected (S4 on 1 -> S1,
//    S4 on 0 -> S2 since "10" is a prefix of 1001).
module sequence_detector (
  input  logic clk,
  input  logic rst_n,
  input  logic data_in,
  output logic sequence_detected
);
  localparam logic [2:0] IDLE = 3'd0,
                         S1   = 3'd1,
                         S2   = 3'd2,
                         S3   = 3'd3,
                         S4   = 3'd4;

  logic [2:0] state, next;

  always_comb begin
    case (state)
      IDLE:    next = data_in ? S1 : IDLE;
      S1:      next = data_in ? S1 : S2;
      S2:      next = data_in ? S1 : S3;
      S3:      next = data_in ? S4 : IDLE;
      S4:      next = data_in ? S1 : S2;
      default: next = IDLE;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= IDLE;
    else        state <= next;
  end

  assign sequence_detected = (state == S4);
endmodule
