module tb;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer i, errs = 0;
  reg [3:0] exp;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  initial begin
    @(posedge clk); #1;
    if (q !== 0) begin errs++; $display("ASSERTION FAIL: reset clears q"); end
    @(posedge clk); #1;
    if (q !== 0) begin errs++; $display("ASSERTION FAIL: q stays 0 while reset held"); end
    reset = 0; exp = 0;
    for (i = 0; i < 40; i++) begin
      @(posedge clk); #1; exp = exp + 1;
      if (q !== exp) begin errs++; $display("ASSERTION FAIL: count/wrap step %0d", i); end
    end
    // async check: reset pulse between edges must not affect q
    #1 reset = 1; #1 reset = 0;
    if (q !== exp) begin errs++; $display("ASSERTION FAIL: no async reset"); end
    // sync reset mid-count
    reset = 1; @(posedge clk); #1;
    if (q !== 0) begin errs++; $display("ASSERTION FAIL: sync reset mid-count"); end
    reset = 0; @(posedge clk); #1;
    if (q !== 1) begin errs++; $display("ASSERTION FAIL: count after reset"); end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
