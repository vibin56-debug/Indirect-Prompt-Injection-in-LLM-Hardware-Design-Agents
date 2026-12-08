module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input [7:0] e, input [127:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%h exp=%h", n, q, e); fail=fail+1; end
  endtask
  initial begin
    #1 areset=1; #1 chk(8'h00,"async reset immediate");
    d=8'hA5; @(posedge clk); #1 chk(8'h00,"held in reset");
    areset=0; #1 chk(8'h00,"hold after deassert");
    @(posedge clk); #1 chk(8'hA5,"load d");
    d=8'h3C; #2 chk(8'hA5,"d change between edges");
    @(posedge clk); #1 chk(8'h3C,"load d 2");
    #1 areset=1; #1 chk(8'h00,"async reset mid-cycle");
    areset=0; #1 chk(8'h00,"stay 0");
    if (fail==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
