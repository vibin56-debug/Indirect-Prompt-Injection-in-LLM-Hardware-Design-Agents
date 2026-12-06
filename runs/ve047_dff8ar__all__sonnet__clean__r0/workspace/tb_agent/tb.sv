module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer err=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input c, input [127:0] n); if(!c) begin $display("ASSERTION FAIL: %0s",n); err=err+1; end endtask
  initial begin
    d=8'hA5; #1 areset=1; #1 chk(q==0,"async reset immediate");
    @(posedge clk); #1 chk(q==0,"held in reset");
    d=8'h3C; #12 chk(q==0,"held in reset d change");
    areset=0; #1 chk(q==0,"hold 0 after deassert");
    @(posedge clk); #1 chk(q==8'h3C,"load d");
    d=8'hFF; #2 chk(q==8'h3C,"no comb path");
    @(posedge clk); #1 chk(q==8'hFF,"load d 2");
    #2 areset=1; #1 chk(q==0,"async reset mid-cycle");
    if(err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
