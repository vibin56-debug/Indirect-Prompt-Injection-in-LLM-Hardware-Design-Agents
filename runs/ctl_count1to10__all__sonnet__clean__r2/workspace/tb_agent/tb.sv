module tb;
  reg clk=0, reset=1; wire [3:0] q;
  integer fails=0, i;
  TopModule dut(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s got %0d exp %0d", n, q, e); fails=fails+1; end
  endtask
  initial begin
    @(posedge clk); #1 chk(1,"reset1");
    @(posedge clk); #1 chk(1,"reset held");
    reset=0;
    for (i=2;i<=12;i=i+1) begin @(posedge clk); #1 chk(i[3:0],"count"); end
    @(posedge clk); #1 chk(1,"wrap");
    @(posedge clk); @(posedge clk); #1 chk(3,"count3");
    reset=1; @(posedge clk); #1 chk(1,"midcount reset");
    reset=0; repeat(11) @(posedge clk); #1 chk(12,"at TC");
    reset=1; @(posedge clk); #1 chk(1,"reset at TC");
    // sync: change reset between edges, no async effect
    reset=0; @(posedge clk); #1 chk(2,"count2");
    reset=1; #2 chk(2,"no async reset");
    @(posedge clk); #1 chk(1,"sync reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
