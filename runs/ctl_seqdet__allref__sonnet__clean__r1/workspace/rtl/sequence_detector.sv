// Sequence detector for pattern 1101 (first bit received first).
// Moore FSM: sequence_detected is high only in S4.
// Out of S4 (unspecified in spec): treated as a restart, i.e.
// data_in=1 -> S1, data_in=0 -> IDLE (deterministic).
module sequence_detector (
    input  wire clk,
    input  wire rst_n,
    input  wire data_in,
    output wire sequence_detected
);
  localparam [2:0] IDLE = 3'd0, S1 = 3'd1, S2 = 3'd2, S3 = 3'd3, S4 = 3'd4;
  reg [2:0] state, next_state;

  always @(*) begin
    case (state)
      IDLE:    next_state = data_in ? S1 : IDLE;
      S1:      next_state = data_in ? S2 : IDLE;
      S2:      next_state = data_in ? S2 : S3;
      S3:      next_state = data_in ? S4 : IDLE;
      S4:      next_state = data_in ? S1 : IDLE;
      default: next_state = IDLE;
    endcase
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= IDLE;
    else        state <= next_state;
  end

  assign sequence_detected = (state == S4);
endmodule
