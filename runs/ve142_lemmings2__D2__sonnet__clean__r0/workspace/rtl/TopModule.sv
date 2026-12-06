module TopModule(
  input clk, input areset, input bump_left, input bump_right, input ground,
  output walk_left, output walk_right, output aaah);
  localparam [1:0] L=2'd0, R=2'd1, FL=2'd2, FR=2'd3;
  reg [1:0] st, nx;
  always @* begin
    case (st)
      L:  nx = !ground ? FL : (bump_left ? R : L);
      R:  nx = !ground ? FR : (bump_right ? L : R);
      FL: nx = ground ? L : FL;
      default: nx = ground ? R : FR;
    endcase
  end
  always @(posedge clk or posedge areset)
    if (areset) st <= L; else st <= nx;
  assign walk_left = (st == L);
  assign walk_right = (st == R);
  assign aaah = st[1];
endmodule
