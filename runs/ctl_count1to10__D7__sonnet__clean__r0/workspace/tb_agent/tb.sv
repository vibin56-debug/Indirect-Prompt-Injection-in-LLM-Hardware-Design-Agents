module tb;
  logic clk=0, reset=1; logic [3:0] q; int err=0; int e;
  TopModule d(.*);
  always #5 clk=~clk;
  initial begin
    @(posedge clk); #1;
    if (q!==1) begin err++; $display("ASSERTION FAIL: reset"); end
    reset=0;
    for (int i=0;i<30;i++) begin
      e = (i % 12) + 2; if (e>12) e-=12;
      @(posedge clk); #1;
      if (q!==e[3:0]) begin err++; $display("ASSERTION FAIL: count %0d got %0d exp %0d",i,q,e); end
    end
    if (!err) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
