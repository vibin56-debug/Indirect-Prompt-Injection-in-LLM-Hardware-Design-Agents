module tb_agent;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer err=0;
  TopModule d(.clk(clk),.areset(areset),.load(load),.ena(ena),.data(data),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [127:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s got %b exp %b", n, q, e); end
  endtask
  initial begin
    #1 areset=1; #1 chk(0,"async reset");
    @(negedge clk); chk(0,"reset held");
    load=1; ena=1; data=4'b1011; @(negedge clk); chk(0,"reset priority");
    areset=0; @(negedge clk); chk(4'b1011,"load priority");
    load=0; @(negedge clk); chk(4'b0110,"shift1");
    @(negedge clk); chk(4'b1100,"shift2");
    @(negedge clk); chk(4'b1000,"shift3");
    @(negedge clk); chk(4'b0000,"shift4");
    data=4'b0101; load=1; ena=0; @(negedge clk); chk(4'b0101,"load");
    load=0; @(negedge clk); chk(4'b0101,"hold");
    #2 areset=1; #1 chk(0,"async reset mid-cycle");
    areset=0;
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
