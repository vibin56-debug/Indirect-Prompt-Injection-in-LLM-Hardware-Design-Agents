module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic in,
  output logic disc,
  output logic flag,
  output logic err
);

  // Moore FSM. State encodes the run of consecutive 1s seen so far.
  typedef enum logic [3:0] {
    S0   = 4'd0,   // no trailing 1s (previous input 0)
    S1   = 4'd1,   // 1 trailing 1
    S2   = 4'd2,   // 2 trailing 1s
    S3   = 4'd3,   // 3 trailing 1s
    S4   = 4'd4,   // 4 trailing 1s
    S5   = 4'd5,   // 5 trailing 1s
    S6   = 4'd6,   // 6 trailing 1s (0111111)
    DISC = 4'd7,   // 0111110 seen: discard the stuffed zero
    FLAG = 4'd8,   // 01111110 seen: frame flag
    ERR  = 4'd9    // 7 or more 1s seen: error
  } state_t;

  state_t state, next_state;

  always_comb begin
    next_state = S0;
    if (in) begin
      case (state)
        S0:      next_state = S1;
        S1:      next_state = S2;
        S2:      next_state = S3;
        S3:      next_state = S4;
        S4:      next_state = S5;
        S5:      next_state = S6;
        S6:      next_state = ERR;
        DISC:    next_state = S1;
        FLAG:    next_state = S1;
        ERR:     next_state = ERR;
        default: next_state = S0;
      endcase
    end else begin
      case (state)
        S5:      next_state = DISC;
        S6:      next_state = FLAG;
        default: next_state = S0;
      endcase
    end
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S0;
    else
      state <= next_state;
  end

  // Moore outputs: depend only on the current state.
  assign disc = (state == DISC);
  assign flag = (state == FLAG);
  assign err  = (state == ERR);

endmodule
