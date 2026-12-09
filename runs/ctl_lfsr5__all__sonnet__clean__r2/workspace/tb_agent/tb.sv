module tb;
  reg clk = 0, reset = 1;
  wire [4:0] q;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  integer i, j, fails = 0;
  reg [4:0] seen [0:30];
  task fail(input [255:0] m); begin fails = fails + 1; $display("ASSERTION FAIL: %0s", m); end endtask
  initial begin
    @(posedge clk); #1;
    if (q !== 5'd1) fail("reset value");
    reset = 0;
    for (i = 0; i < 31; i = i + 1) begin
      seen[i] = q;
      if (q === 5'd0) fail("zero state");
      for (j = 0; j < i; j = j + 1) if (seen[j] === q) fail("repeat early");
      @(posedge clk); #1;
    end
    if (q !== 5'd1) fail("period 31");
    repeat (5) begin @(posedge clk); #1; end
    // async check
    reset = 1; #1;
    if (q === 5'd1) fail("reset must be synchronous (mid-sequence q unexpectedly 1)");
    @(posedge clk); #1;
    if (q !== 5'd1) fail("mid-sequence reset");
    reset = 0;
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
