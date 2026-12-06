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
  localparam logic [1:0] WL = 2'd0;
  localparam logic [1:0] WR = 2'd1;
  localparam logic [1:0] FL = 2'd2;
  localparam logic [1:0] FR = 2'd3;

  logic [1:0] state, next;

  always_comb begin
    case (state)
      WL:      next = !ground ? FL : (bump_left ? WR : WL);
      WR:      next = !ground ? FR : (bump_right ? WL : WR);
      FL:      next = ground ? WL : FL;
      default: next = ground ? WR : FR;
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
