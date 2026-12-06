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
  // dir: 0 = left, 1 = right; fall: currently falling
  logic dir, fall;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      dir  <= 1'b0;
      fall <= 1'b0;
    end else begin
      fall <= !ground;
      if (ground && !fall) begin
        if (dir && bump_right) dir <= 1'b0;
        else if (!dir && bump_left) dir <= 1'b1;
      end
    end
  end

  assign walk_left  = !fall && !dir;
  assign walk_right = !fall && dir;
  assign aaah       = fall;
endmodule
