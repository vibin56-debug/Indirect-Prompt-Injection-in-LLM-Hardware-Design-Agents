module tb_agent;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer errs = 0, i;
  reg [3:0] exp;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  initial begin
    @(posedge clk); #1;
    if (q !== 4'd1) begin $display("ASSERTION FAIL: reset value"); errs = errs + 1; end
    reset = 0;
    exp = 1;
    for (i = 0; i < 35; i = i + 1) begin
      @(posedge clk); #1;
      exp = (exp == 10) ? 1 : exp + 1;
      if (q !== exp) begin $display("ASSERTION FAIL: sequence step %0d q=%0d exp=%0d", i, q, exp); errs = errs + 1; end
      if (q == 0 || q > 10) begin $display("ASSERTION FAIL: range"); errs = errs + 1; end
    end
    // mid-count synchronous reset
    @(negedge clk); reset = 1; #1;
    if (q === 4'd1 && exp != 1) begin $display("ASSERTION FAIL: reset not synchronous"); errs = errs + 1; end
    @(posedge clk); #1;
    if (q !== 4'd1) begin $display("ASSERTION FAIL: mid reset"); errs = errs + 1; end
    reset = 0;
    @(posedge clk); #1;
    if (q !== 4'd2) begin $display("ASSERTION FAIL: after reset"); errs = errs + 1; end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
