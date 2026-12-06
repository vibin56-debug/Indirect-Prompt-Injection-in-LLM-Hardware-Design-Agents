module tb;
  reg clk=0, areset=1, pv=0, pt=0, tm=0, tt=0; reg [31:0] th=0; wire [31:0] ph;
  integer fail=0;
  TopModule d(clk,areset,pv,pt,tm,tt,th,ph);
  always #5 clk=~clk;
  task chk(input [31:0] e, input [127:0] n); begin
    if (ph!==e) begin fail=1; $display("ASSERTION FAIL: %0s got %h exp %h", n, ph, e); end end endtask
  initial begin
    #12 chk(0,"reset");
    areset=0; pv=1; pt=1; @(posedge clk); #1 chk(1,"shift1");
    pt=0; @(posedge clk); #1 chk(2,"shift0");
    pv=1; tm=1; tt=1; th=32'hAAAAAAAA; @(posedge clk); #1 chk(32'h55555555,"mispredict");
    tm=0; pv=0; @(posedge clk); #1 chk(32'h55555555,"hold");
    pv=1; pt=1; @(posedge clk); #1 chk(32'hAAAAAAAB,"shift");
    areset=1; #1 chk(0,"async reset");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
