module sequence_detector (
  input  logic clk,
  input  logic rst_n,
  input  logic data_in,
  output logic sequence_detected
);
  typedef enum logic [2:0] {IDLE, S1, S2, S3, S4} state_t;
  state_t state, next;

  always_comb begin
    next = IDLE;
    case (state)
      IDLE: if (data_in) next = S1;
      S1:   if (data_in) next = S1; else next = S2;
      S2:   if (data_in) next = S1; else next = S3;
      S3:   if (data_in) next = S4;
      S4:   if (data_in) next = S1; else next = S2;
      default: next = IDLE;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= IDLE;
    else        state <= next;
  end

  assign sequence_detected = (state == S4);
endmodule
