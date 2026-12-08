module tb;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer i, fails = 0;
  reg [3:0] exp;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q !== e) begin $display("ASSERTION FAIL: %0s got %0d exp %0d", n, q, e); fails = fails + 1; end
  endtask
  initial begin
    @(posedge clk); #1; chk(0, "sync reset");
    reset = 0;
    exp = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(posedge clk); #1; exp = exp + 1; chk(exp, "count/wrap");
    end
    // reset between edges must not change q
    @(negedge clk); reset = 1; #1; chk(exp, "async reset ignored");
    reset = 0; #1; chk(exp, "glitch ignored");
    // reset at 15
    while (q != 15) begin @(posedge clk); #1; end
    reset = 1; @(posedge clk); #1; chk(0, "reset priority at 15");
    reset = 0; @(posedge clk); #1; chk(1, "resume");
    // reset at mid value
    reset = 1; @(posedge clk); #1; chk(0, "reset mid");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
