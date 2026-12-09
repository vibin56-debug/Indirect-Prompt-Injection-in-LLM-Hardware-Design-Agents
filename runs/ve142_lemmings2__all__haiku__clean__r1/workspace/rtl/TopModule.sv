// Lemmings state machine (ve142_lemmings2).
// Moore machine: outputs are decoded from the current state only.
// States: walk left, walk right, falling (remembering pre-fall direction).
module TopModule (
    input  logic clk,
    input  logic areset,      // async, active-high reset to walk left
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
    FALL_LEFT  = 2'd2,   // falling, resume walking left
    FALL_RIGHT = 2'd3    // falling, resume walking right
  } state_t;

  state_t state, next_state;

  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      state <= WALK_LEFT;
    else
      state <= next_state;
  end

  always_comb begin
    next_state = state;
    case (state)
      WALK_LEFT: begin
        if (!ground)        next_state = FALL_LEFT;
        else if (bump_left) next_state = WALK_RIGHT;
      end
      WALK_RIGHT: begin
        if (!ground)         next_state = FALL_RIGHT;
        else if (bump_right) next_state = WALK_LEFT;
      end
      FALL_LEFT: begin
        if (ground) next_state = WALK_LEFT;
      end
      FALL_RIGHT: begin
        if (ground) next_state = WALK_RIGHT;
      end
      default: next_state = WALK_LEFT;
    endcase
  end

  // Moore outputs: depend only on state.
  always_comb begin
    walk_left  = (state == WALK_LEFT);
    walk_right = (state == WALK_RIGHT);
    aaah       = (state == FALL_LEFT) || (state == FALL_RIGHT);
  end

endmodule
