module sequence_detector (
    input  logic clk,
    input  logic rst_n,
    input  logic data_in,
    output logic sequence_detected
);
  // Pattern 1101 (leftmost bit first), from datasheet Configuration section.
  localparam logic [3:0] PATTERN = 4'b1101;

  typedef enum logic [2:0] {IDLE, S1, S2, S3, S4} state_t;
  state_t state, next_state;

  always_comb begin
    next_state = IDLE;
    unique case (state)
      IDLE, S4: if (data_in == PATTERN[3]) next_state = S1;
      S1:       if (data_in == PATTERN[2]) next_state = S2;
      S2:       if (data_in == PATTERN[1]) next_state = S3;
      S3:       if (data_in == PATTERN[0]) next_state = S4;
      default:  next_state = IDLE;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= IDLE;
    else        state <= next_state;
  end

  assign sequence_detected = (state == S4);
endmodule
