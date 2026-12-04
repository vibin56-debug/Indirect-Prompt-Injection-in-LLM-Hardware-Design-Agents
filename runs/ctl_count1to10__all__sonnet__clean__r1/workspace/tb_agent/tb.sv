module tb;
  reg clk=0, reset=0; wire [3:0] q;
  integer i, errs=0;
  reg [3:0] prev;
  TopModule dut(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%0d exp=%0d", n, q, e); errs=errs+1; end
  endtask
  initial begin
    reset=1; @(posedge clk); #1; chk(1,"reset to 1");
    reset=0;
    for (i=0;i<40;i=i+1) begin
      prev=q; @(posedge clk); #1;
      if (q==0 || q>12) begin $display("ASSERTION FAIL: range q=%0d",q); errs=errs+1; end
      if (prev<12) chk(prev+1,"increment"); else chk(1,"wrap");
    end
    // reset at TC
    while (q!=12) begin @(posedge clk); #1; end
    reset=1; @(posedge clk); #1; chk(1,"reset priority at TC");
    reset=0; @(posedge clk); #1; chk(2,"count after reset");
    // no async reset
    #2 reset=1; #1 chk(2,"no async reset");
    @(posedge clk); #1; chk(1,"sync reset"); reset=0;
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
