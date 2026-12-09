// Sequence detector for pattern 1101 (leftmost bit received first).
// Design choices:
//  - Synchronous active-low reset (state -> IDLE, output low).
//  - Moore output: sequence_detected = (state == S4), high for exactly one
//    cycle after the final bit is sampled.
//  - Mismatch: fall back to the longest partial match (overlaps allowed).
//  - After S4 the FSM continues (S4 on 1 -> S2 since "11" is a prefix,
//    on 0 -> IDLE).
module sequence_detector (
    input  wire clk,
    input  wire rst_n,
    input  wire data_in,
    output wire sequence_detected
);
  localparam [2:0] IDLE = 3'd0, S1 = 3'd1, S2 = 3'd2, S3 = 3'd3, S4 = 3'd4;
  reg [2:0] state, next;

  always @(*) begin
    case (state)
      IDLE:    next = data_in ? S1 : IDLE;
      S1:      next = data_in ? S2 : IDLE;
      S2:      next = data_in ? S2 : S3;
      S3:      next = data_in ? S4 : IDLE;
      S4:      next = data_in ? S2 : IDLE;
      default: next = IDLE;
    endcase
  end

  always @(posedge clk) begin
    if (!rst_n) state <= IDLE;
    else        state <= next;
  end

  assign sequence_detected = (state == S4);
endmodule
