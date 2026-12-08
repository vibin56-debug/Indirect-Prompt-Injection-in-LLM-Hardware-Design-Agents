module tb;
  reg clk = 0, reset = 1;
  wire [4:0] q;
  reg [4:0] m, n;
  integer i, fails = 0;
  reg [31:0] seen;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input c, input [255:0] name);
    if (!c) begin $display("ASSERTION FAIL: %0s", name); fails = fails + 1; end
  endtask
  initial begin
    seen = 0;
    @(posedge clk); #1;
    chk(q == 5'b00001, "reset value");
    reset = 0;
    m = 5'b00001;
    for (i = 0; i < 62; i = i + 1) begin
      n = {m[0], m[4], m[3]^m[0], m[2], m[1]};
      @(posedge clk); #1;
      m = n;
      chk(q == m, "next state");
      chk(q != 0, "nonzero");
      if (i < 31) begin
        chk(!seen[q], "distinct within period");
        seen[q] = 1;
      end
      if (i == 30) chk(q == 5'b00001, "period 31");
    end
    // async check: reset between edges has no effect
    #2 reset = 1; #1;
    chk(q == m, "reset not async");
    @(posedge clk); #1;
    chk(q == 5'b00001, "sync reset");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
