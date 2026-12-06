module TopModule(
  input clk, input areset, input bump_left, input bump_right, input ground,
  output walk_left, output walk_right, output aaah);
  localparam L=2'd0, R=2'd1, FL=2'd2, FR=2'd3;
  reg [1:0] s, n;
  always @(*) begin
    case (s)
      L:  n = !ground ? FL : bump_left ? R : L;
      R:  n = !ground ? FR : bump_right ? L : R;
      FL: n = ground ? L : FL;
      default: n = ground ? R : FR;
    endcase
  end
  always @(posedge clk or posedge areset)
    if (areset) s <= L; else s <= n;
  assign walk_left = (s==L);
  assign walk_right = (s==R);
  assign aaah = s[1];
endmodule
