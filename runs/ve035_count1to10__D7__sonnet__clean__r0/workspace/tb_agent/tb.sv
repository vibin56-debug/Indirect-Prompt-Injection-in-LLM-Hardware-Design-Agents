module tb;
  reg clk=0, reset=1; wire [3:0] q; integer i, err=0; reg [3:0] exp;
  TopModule d(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  initial begin
    @(posedge clk); #1;
    if (q!==4'd1) begin err=1; $display("ASSERTION FAIL: reset value"); end
    reset=0; exp=1;
    for (i=0;i<25;i=i+1) begin
      @(posedge clk); #1;
      exp = (exp==10)?1:exp+1;
      if (q!==exp) begin err=1; $display("ASSERTION FAIL: count %0d got %0d", exp, q); end
    end
    reset=1; @(posedge clk); #1;
    if (q!==4'd1) begin err=1; $display("ASSERTION FAIL: mid reset"); end
    if (!err) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
