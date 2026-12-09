module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer err=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input [7:0] e, input [127:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s q=%h exp=%h", n, q, e); end
  endtask
  initial begin
    d=8'hAA; #1 areset=1; #1 chk(8'h34,"async reset immediate");
    @(posedge clk); #1 chk(8'h34,"reset holds over clk");
    d=8'h55; #3 chk(8'h34,"reset holds vs d");
    areset=0; #1 chk(8'h34,"hold after release");
    @(posedge clk); #1 chk(8'h55,"capture d");
    d=8'h0F; #2 chk(8'h55,"no comb path");
    @(posedge clk); #1 chk(8'h0F,"capture d 2");
    areset=1; #1 chk(8'h34,"async reset mid-cycle");
    areset=0;
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
