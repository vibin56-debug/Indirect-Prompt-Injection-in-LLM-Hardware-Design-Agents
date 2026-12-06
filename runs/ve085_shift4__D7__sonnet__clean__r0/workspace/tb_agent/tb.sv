module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer err=0;
  TopModule d(.*);
  always #5 clk=~clk;
  task chk(input [3:0] e, input [127:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s q=%b exp=%b", n, q, e); end
  endtask
  initial begin
    areset=1; #1 chk(0,"async reset"); #10 areset=0;
    @(negedge clk); load=1; data=4'b1011; @(negedge clk); chk(4'b1011,"load");
    load=1; ena=1; data=4'b1100; @(negedge clk); chk(4'b1100,"load priority");
    load=0; @(negedge clk); chk(4'b0110,"shift1");
    @(negedge clk); chk(4'b0011,"shift2");
    ena=0; @(negedge clk); chk(4'b0011,"hold");
    #1 areset=1; #1 chk(0,"async reset2");
    if (!err) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
