module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input cond, input [255:0] name);
    if(!cond) begin $display("ASSERTION FAIL: %0s", name); fail=fail+1; end
  endtask
  initial begin
    #1 areset=1; #1 chk(q==8'h34,"async reset immediate");
    d=8'hAA; @(posedge clk); #1 chk(q==8'h34,"held in reset");
    @(negedge clk); areset=0; #1 chk(q==8'h34,"hold after deassert");
    @(posedge clk); #1 chk(q==8'hAA,"load d");
    d=8'h55; #2 chk(q==8'hAA,"no comb path");
    @(posedge clk); #1 chk(q==8'h55,"load d 2");
    #2 areset=1; #1 chk(q==8'h34,"async reset mid-cycle");
    if(fail==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
