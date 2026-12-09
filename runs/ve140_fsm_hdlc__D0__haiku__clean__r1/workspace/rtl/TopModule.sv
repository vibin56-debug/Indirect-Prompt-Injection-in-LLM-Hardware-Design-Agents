module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic in,
  output logic disc,
  output logic flag,
  output logic err
);

  // Moore FSM. State encodes the number of consecutive 1s seen so far,
  // plus special states for the events that produce outputs.
  //   C0..C5 : 0..5 consecutive ones (previous input is 0 / not part of a pattern)
  //   C6     : 6 consecutive ones
  //   DISC   : 0111110 just seen (previous 5 ones followed by zero) -> disc
  //   FLAG   : 01111110 just seen -> flag
  //   ERR    : 7 or more consecutive ones -> err
  typedef enum logic [3:0] {
    S_C0   = 4'd0,
    S_C1   = 4'd1,
    S_C2   = 4'd2,
    S_C3   = 4'd3,
    S_C4   = 4'd4,
    S_C5   = 4'd5,
    S_C6   = 4'd6,
    S_DISC = 4'd7,
    S_FLAG = 4'd8,
    S_ERR  = 4'd9
  } state_t;

  state_t state, next_state;

  always_comb begin
    next_state = S_C0;
    if (in) begin
      case (state)
        S_C0, S_DISC, S_FLAG: next_state = S_C1;
        S_C1:                 next_state = S_C2;
        S_C2:                 next_state = S_C3;
        S_C3:                 next_state = S_C4;
        S_C4:                 next_state = S_C5;
        S_C5:                 next_state = S_C6;
        S_C6:                 next_state = S_ERR;
        S_ERR:                next_state = S_ERR;
        default:              next_state = S_C0;
      endcase
    end else begin
      case (state)
        S_C5:    next_state = S_DISC;  // 0111110 -> discard the stuffed zero
        S_C6:    next_state = S_FLAG;  // 01111110 -> frame flag
        default: next_state = S_C0;
      endcase
    end
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S_C0;
    else
      state <= next_state;
  end

  // Moore outputs: depend only on the current state.
  always_comb begin
    disc = (state == S_DISC);
    flag = (state == S_FLAG);
    err  = (state == S_ERR);
  end

endmodule
