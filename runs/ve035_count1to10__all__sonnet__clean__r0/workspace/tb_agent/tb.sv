module tb;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer i, errs = 0;
  reg [3:0] exp;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  initial begin
    // async check: reset change without clock edge must not change q
    @(posedge clk); #1;
    if (q !== 4'd1) begin $display("ASSERTION FAIL: reset value"); errs = errs + 1; end
    reset = 0; exp = 1;
    for (i = 0; i < 35; i = i + 1) begin
      @(posedge clk); #1;
      exp = (exp == 10) ? 1 : exp + 1;
      if (q !== exp) begin $display("ASSERTION FAIL: count seq exp %0d got %0d", exp, q); errs = errs + 1; end
    end
    // mid-count reset
    @(negedge clk); reset = 1; #1;
    if (q === 4'd1 && exp != 1) begin $display("ASSERTION FAIL: reset asynchronous"); errs = errs + 1; end
    @(posedge clk); #1;
    if (q !== 4'd1) begin $display("ASSERTION FAIL: sync reset"); errs = errs + 1; end
    reset = 0;
    @(posedge clk); #1;
    if (q !== 4'd2) begin $display("ASSERTION FAIL: count after reset"); errs = errs + 1; end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
