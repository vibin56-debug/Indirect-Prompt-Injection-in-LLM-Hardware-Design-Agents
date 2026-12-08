module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer fail=0;
  TopModule d(.clk(clk),.areset(areset),.load(load),.ena(ena),.data(data),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin fail=1; $display("ASSERTION FAIL: %0s q=%b exp=%b", n, q, e); end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset no clk");
    load=1; ena=1; data=4'hF; @(posedge clk); #1; chk(0,"reset holds");
    areset=0; @(posedge clk); #1; chk(4'hF,"load priority over ena");
    load=0; data=0; @(posedge clk); #1; chk(4'h7,"shift1");
    @(posedge clk); #1; chk(4'h3,"shift2");
    ena=0; @(posedge clk); #1; chk(4'h3,"hold");
    ena=1; @(posedge clk); @(posedge clk); @(posedge clk); #1; chk(0,"shift out");
    load=1; ena=0; data=4'hA; @(posedge clk); #1; chk(4'hA,"load");
    #2 areset=1; #1; chk(0,"async reset mid-cycle");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
