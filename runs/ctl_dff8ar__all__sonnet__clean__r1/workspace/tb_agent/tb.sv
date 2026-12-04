module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input [7:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%h exp=%h", n, q, e); fail=1; end
  endtask
  initial begin
    d=8'hA5; #1 areset=1; #1 chk(8'h34,"async reset");
    @(posedge clk); #1 chk(8'h34,"held in reset");
    d=8'h5A; @(posedge clk); #1 chk(8'h34,"held in reset 2");
    @(negedge clk); areset=0; #1 chk(8'h34,"keeps value after release");
    @(posedge clk); #1 chk(8'h5A,"load d");
    d=8'h0F; #1 chk(8'h5A,"no comb path");
    @(posedge clk); #1 chk(8'h0F,"load d 2");
    #2 areset=1; #1 chk(8'h34,"async reset mid-cycle");
    #1 areset=0;
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
