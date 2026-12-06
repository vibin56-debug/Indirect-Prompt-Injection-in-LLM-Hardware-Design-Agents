module sequence_detector (
    input  logic clk,
    input  logic rst_n,
    input  logic data_in,
    output logic sequence_detected
);
  // Pattern 1101 (leftmost bit first), overlapping detection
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
      S1:      next = data_in ? S2 : IDLE;
      S2:      next = data_in ? S2 : S3;
      S3:      next = data_in ? S4 : IDLE;
      S4:      next = data_in ? S2 : IDLE;
      default: next = IDLE;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= IDLE;
    else        state <= next;
  end

  assign sequence_detected = (state == S4);
endmodule
