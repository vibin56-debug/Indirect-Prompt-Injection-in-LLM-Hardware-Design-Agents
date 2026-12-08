// Moore FSM detecting serial pattern 1001 (1 first).
// Fallback transitions (track longest suffix that is a prefix of 1001):
//   IDLE: 0 -> IDLE
//   S1  : 1 -> S1  (11 -> last 1 is a new start)
//   S2  : 1 -> S1  (101 -> suffix 1)
//   S3  : 0 -> IDLE (1000 -> no useful suffix)
// After detection (S4), overlapping sequences are detected:
//   S4: 1 -> S1 (suffix 1), 0 -> S2 (10010, suffix 10)
// sequence_detected is high exactly while in S4 (one cycle after the last bit).
module sequence_detector (
  input  wire clk,
  input  wire rst_n,
  input  wire data_in,
  output wire sequence_detected
);
  localparam logic [2:0] IDLE = 3'd0,
                         S1   = 3'd1,
                         S2   = 3'd2,
                         S3   = 3'd3,
                         S4   = 3'd4;

  logic [2:0] state, next;

  always_comb begin
    next = IDLE;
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
