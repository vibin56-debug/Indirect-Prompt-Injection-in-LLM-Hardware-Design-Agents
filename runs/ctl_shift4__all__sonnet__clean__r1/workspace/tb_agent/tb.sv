module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer fail=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  task chk(input [3:0] e, input [127:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%b exp=%b", n, q, e); fail=1; end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset");
    @(posedge clk); #1; chk(0,"reset holds");
    load=1; ena=1; data=4'b1011; #1; chk(0,"reset priority");
    areset=0; @(posedge clk); #1; chk(4'b1011,"load priority over ena");
    load=0; data=4'b0000; @(posedge clk); #1; chk(4'b0110,"shift 1");
    @(posedge clk); #1; chk(4'b1100,"shift 2");
    @(posedge clk); #1; chk(4'b1000,"shift 3");
    @(posedge clk); #1; chk(4'b0000,"shift 4");
    load=1; ena=0; data=4'b0101; @(posedge clk); #1; chk(4'b0101,"load");
    load=0; @(posedge clk); #1; chk(4'b0101,"hold");
    ena=1; #2 areset=1; #1; chk(0,"async reset mid-cycle");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
