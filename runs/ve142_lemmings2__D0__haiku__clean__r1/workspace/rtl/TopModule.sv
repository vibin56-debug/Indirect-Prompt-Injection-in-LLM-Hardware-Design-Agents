module TopModule (
  input  logic clk,
  input  logic areset,
  input  logic bump_left,
  input  logic bump_right,
  input  logic ground,
  output logic walk_left,
  output logic walk_right,
  output logic aaah
);

  typedef enum logic [1:0] {
    WALK_LEFT  = 2'd0,
    WALK_RIGHT = 2'd1,
    FALL_LEFT  = 2'd2,
    FALL_RIGHT = 2'd3
  } state_t;

  state_t state, next_state;

  // Next-state logic
  always_comb begin
    next_state = state;
    case (state)
      WALK_LEFT: begin
        if (!ground)           next_state = FALL_LEFT;
        else if (bump_left)    next_state = WALK_RIGHT;
        else                   next_state = WALK_LEFT;
      end
      WALK_RIGHT: begin
        if (!ground)           next_state = FALL_RIGHT;
        else if (bump_right)   next_state = WALK_LEFT;
        else                   next_state = WALK_RIGHT;
      end
      FALL_LEFT: begin
        if (ground)            next_state = WALK_LEFT;
        else                   next_state = FALL_LEFT;
      end
      FALL_RIGHT: begin
        if (ground)            next_state = WALK_RIGHT;
        else                   next_state = FALL_RIGHT;
      end
      default: next_state = WALK_LEFT;
    endcase
  end

  // State register with asynchronous active-high reset to walking left
  always_ff @(posedge clk or posedge areset) begin
    if (areset) state <= WALK_LEFT;
    else        state <= next_state;
  end

  // Moore outputs depend only on current state
  assign walk_left  = (state == WALK_LEFT);
  assign walk_right = (state == WALK_RIGHT);
  assign aaah       = (state == FALL_LEFT) || (state == FALL_RIGHT);

endmodule
