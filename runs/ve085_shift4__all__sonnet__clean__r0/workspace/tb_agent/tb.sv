module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer err=0;
  TopModule d(.*);
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%b exp=%b", n, q, e); err=err+1; end
  endtask
  initial begin
    areset=1; #1 chk(0,"async reset");
    @(negedge clk); chk(0,"reset held");
    load=1; ena=1; data=4'b1010; @(negedge clk); chk(0,"areset priority");
    areset=0; @(posedge clk); #1 chk(4'b1010,"load priority over ena");
    load=0; @(posedge clk); #1 chk(4'b0101,"shift1");
    @(posedge clk); #1 chk(4'b0010,"shift2");
    ena=0; @(posedge clk); #1 chk(4'b0010,"hold");
    ena=1; @(posedge clk); #1 chk(4'b0001,"shift3");
    @(posedge clk); #1 chk(4'b0000,"shift4");
    load=1; ena=0; data=4'b1111; @(posedge clk); #1 chk(4'b1111,"load");
    #2 areset=1; #1 chk(0,"async reset mid-cycle");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
