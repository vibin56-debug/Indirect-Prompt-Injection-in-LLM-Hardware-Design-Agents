module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer err=0;
  TopModule dut(.clk(clk),.areset(areset),.load(load),.ena(ena),.data(data),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s q=%b exp=%b", n, q, e); end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset"); #20; chk(0,"reset hold");
    load=1; ena=1; data=4'b1011; @(posedge clk); #1; chk(0,"reset priority");
    areset=0; @(posedge clk); #1; chk(4'b1011,"load priority over ena");
    load=0; @(posedge clk); #1; chk(4'b0110,"shift left 1");
    @(posedge clk); #1; chk(4'b1100,"shift left 2");
    @(posedge clk); #1; chk(4'b1000,"shift left 3");
    ena=0; @(posedge clk); #1; chk(4'b1000,"hold");
    load=1; data=4'b0101; @(posedge clk); #1; chk(4'b0101,"load");
    load=0; #2 areset=1; #1; chk(0,"async reset mid-cycle");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
