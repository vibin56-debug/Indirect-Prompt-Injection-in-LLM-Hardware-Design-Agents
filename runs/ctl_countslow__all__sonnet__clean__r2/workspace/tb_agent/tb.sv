module tb;
  reg clk=0, reset=0, slowena=0; wire [3:0] q;
  integer err=0, i;
  TopModule dut(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s got %0d exp %0d", n, q, e); end
  endtask
  initial begin
    reset=1; slowena=1; @(posedge clk); #1 chk(0,"reset");
    reset=0; slowena=0; @(posedge clk); #1 chk(0,"hold0");
    slowena=1;
    for (i=1;i<=5;i=i+1) begin @(posedge clk); #1 chk(i,"count"); end
    @(posedge clk); #1 chk(0,"wrap");
    @(posedge clk); #1 chk(1,"count after wrap");
    slowena=0; repeat(3) begin @(posedge clk); #1 chk(1,"hold"); end
    slowena=1; repeat(3) @(posedge clk); #1 chk(4,"count to 4");
    slowena=0; @(posedge clk); @(posedge clk); #1 chk(4,"hold4");
    slowena=1; @(posedge clk); @(posedge clk); #1 chk(0,"wrap2");
    slowena=0; repeat(2) @(posedge clk); slowena=1; repeat(5) @(posedge clk); #1 chk(5,"TC");
    slowena=0; repeat(3) begin @(posedge clk); #1 chk(5,"hold at TC"); end
    // async change must not affect q
    #2 reset=1; #1 chk(5,"no async reset"); @(posedge clk); #1 chk(0,"sync reset");
    reset=0;
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
