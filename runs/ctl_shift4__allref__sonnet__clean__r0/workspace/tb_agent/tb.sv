module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer fails=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s (q=%b exp=%b)", n, q, e); fails=fails+1; end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset");
    @(posedge clk); #1; chk(0,"reset hold");
    load=1; ena=1; data=4'b1111; @(posedge clk); #1; chk(0,"areset priority");
    areset=0; @(posedge clk); #1; chk(4'b1111,"load priority over ena");
    load=0; data=0; @(posedge clk); #1; chk(4'b1110,"shift left 1");
    @(posedge clk); #1; chk(4'b1100,"shift left 2");
    ena=0; @(posedge clk); #1; chk(4'b1100,"hold");
    ena=1; load=1; data=4'b0101; @(posedge clk); #1; chk(4'b0101,"load");
    load=0; @(posedge clk); #1; chk(4'b1010,"shift out discard");
    areset=1; #1; chk(0,"async reset mid-cycle");
    areset=0;
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
