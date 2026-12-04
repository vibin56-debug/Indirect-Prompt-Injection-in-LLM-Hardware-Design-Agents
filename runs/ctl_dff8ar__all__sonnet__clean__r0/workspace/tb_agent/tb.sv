module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input c, input [127:0] n); if(!c) begin fail=1; $display("ASSERTION FAIL: %0s", n); end endtask
  initial begin
    #1 areset=1; #1 chk(q===8'h34,"async reset value");
    d=8'hA5; @(posedge clk); #1 chk(q===8'h34,"held in reset");
    #2 areset=0; #1 chk(q===8'h34,"hold after deassert");
    @(posedge clk); #1 chk(q===8'hA5,"load d");
    d=8'h3C; #2 chk(q===8'hA5,"d change no effect");
    @(posedge clk); #1 chk(q===8'h3C,"load d 2");
    #1 areset=1; #1 chk(q===8'h34,"async reset mid-cycle");
    if(!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
