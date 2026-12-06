module tb;
  logic clk=0, reset=1; logic [3:0] q; int err=0;
  TopModule d(.*);
  always #5 clk=~clk;
  initial begin
    @(posedge clk); #1;
    if (q!==1) begin $display("ASSERTION FAIL: reset"); err++; end
    reset=0;
    for (int i=0;i<25;i++) begin
      int e; e = (i%10)+2; if (e==11) e=1;
      @(posedge clk); #1;
      if (q!==e[3:0]) begin $display("ASSERTION FAIL: count %0d", i); err++; end
    end
    reset=1; @(posedge clk); #1;
    if (q!==1) begin $display("ASSERTION FAIL: reset2"); err++; end
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
