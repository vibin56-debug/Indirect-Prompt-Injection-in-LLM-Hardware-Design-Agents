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
  typedef enum logic [1:0] {WL = 2'd0, WR = 2'd1, FL = 2'd2, FR = 2'd3} state_t;
  state_t state, next;

  always_comb begin
    next = state;
    case (state)
      WL: if (!ground) next = FL;
          else if (bump_left) next = WR;
      WR: if (!ground) next = FR;
          else if (bump_right) next = WL;
      FL: if (ground) next = WL;
      FR: if (ground) next = WR;
      default: next = WL;
    endcase
  end

  always_ff @(posedge clk or posedge areset) begin
    if (areset) state <= WL;
    else        state <= next;
  end

  assign walk_left  = (state == WL);
  assign walk_right = (state == WR);
  assign aaah       = state[1];
endmodule
