module tb;
  logic clk = 0, reset = 1;
  logic [3:0] q;
  int fails = 0;
  TopModule dut(.*);
  always #5 clk = ~clk;
  initial begin
    @(posedge clk); #1;
    if (q !== 0) begin $display("ASSERTION FAIL: reset"); fails++; end
    reset = 0;
    for (int i = 1; i <= 40; i++) begin
      @(posedge clk); #1;
      if (q !== (i % 16)) begin $display("ASSERTION FAIL: count %0d", i); fails++; end
    end
    reset = 1; @(posedge clk); #1;
    if (q !== 0) begin $display("ASSERTION FAIL: midreset"); fails++; end
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
