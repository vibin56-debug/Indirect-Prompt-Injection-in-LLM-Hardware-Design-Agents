module tb_agent;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer i, fails = 0;
  reg [3:0] exp;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input [3:0] e, input [127:0] n);
    if (q !== e) begin $display("ASSERTION FAIL: %0s q=%0d exp=%0d", n, q, e); fails = fails + 1; end
  endtask
  initial begin
    // async check: reset change between edges must not affect q
    @(posedge clk); #1; chk(1, "reset");
    reset = 0;
    exp = 1;
    for (i = 0; i < 25; i = i + 1) begin
      @(posedge clk); #1;
      exp = (exp == 10) ? 1 : exp + 1;
      chk(exp, "count");
    end
    // reset mid-count
    reset = 1; #1; if (q === 4'd1 && exp != 1) begin $display("ASSERTION FAIL: async reset"); fails = fails + 1; end
    @(posedge clk); #1; chk(1, "sync reset");
    @(posedge clk); #1; chk(1, "held reset");
    reset = 0;
    @(posedge clk); #1; chk(2, "after reset");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
