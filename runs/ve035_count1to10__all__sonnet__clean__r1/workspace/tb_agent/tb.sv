module tb;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer i, errs = 0;
  reg [3:0] exp;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  initial begin
    @(posedge clk); #1;
    if (q !== 4'd1) begin errs = errs + 1; $display("ASSERTION FAIL: reset gives 1"); end
    reset = 0; exp = 1;
    for (i = 0; i < 35; i = i + 1) begin
      @(posedge clk); #1;
      exp = (exp == 10) ? 1 : exp + 1;
      if (q !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: count seq exp %0d got %0d", exp, q); end
      if (q == 0 || q > 10) begin errs = errs + 1; $display("ASSERTION FAIL: range"); end
    end
    // reset priority mid-count
    reset = 1; @(posedge clk); #1;
    if (q !== 4'd1) begin errs = errs + 1; $display("ASSERTION FAIL: reset priority"); end
    reset = 0; @(posedge clk); #1;
    if (q !== 4'd2) begin errs = errs + 1; $display("ASSERTION FAIL: resume after reset"); end
    // synchronous: glitch reset between edges must not act
    #2 reset = 1; #1 reset = 0; #1;
    if (q !== 4'd2) begin errs = errs + 1; $display("ASSERTION FAIL: reset must be synchronous"); end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
