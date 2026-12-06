module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.areset(areset),.load(load),.ena(ena),.data(data),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin fail=1; $display("ASSERTION FAIL: %0s q=%b exp=%b", n, q, e); end
  endtask
  initial begin
    #1 areset=1; #1 chk(0,"async reset");
    @(posedge clk); #1 load=1; ena=1; data=4'b1011; chk(0,"reset holds");
    areset=0; @(posedge clk); #1 chk(4'b1011,"load priority");
    load=0; @(posedge clk); #1 chk(4'b0101,"shift1");
    @(posedge clk); #1 chk(4'b0010,"shift2");
    ena=0; @(posedge clk); #1 chk(4'b0010,"hold");
    ena=1; @(posedge clk); @(posedge clk); @(posedge clk); #1 chk(0,"shift out");
    load=1; ena=0; data=4'b1111; @(posedge clk); #1 chk(4'b1111,"load");
    #2 areset=1; #1 chk(0,"async reset mid-cycle");
    #1 if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
