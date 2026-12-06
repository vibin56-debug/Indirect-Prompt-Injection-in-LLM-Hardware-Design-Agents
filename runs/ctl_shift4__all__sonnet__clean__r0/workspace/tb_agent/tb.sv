module tb;
  reg clk=0, areset=0, load=0, ena=0; reg [3:0] data=0; wire [3:0] q;
  integer fails=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  task chk(input [3:0] e, input [127:0] name);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%b exp=%b", name, q, e); fails=fails+1; end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset");
    @(negedge clk); areset=0;
    load=1; data=4'b1011; @(negedge clk); chk(4'b1011,"load");
    load=1; ena=1; data=4'b0110; @(negedge clk); chk(4'b0110,"load priority");
    load=0; ena=0; data=4'b1111; @(negedge clk); chk(4'b0110,"hold");
    ena=1; @(negedge clk); chk(4'b1100,"shift1");
    @(negedge clk); chk(4'b1000,"shift2");
    @(negedge clk); chk(4'b0000,"shift3");
    load=1; ena=0; data=4'b0101; @(negedge clk); chk(4'b0101,"load ena0");
    load=0; areset=1; #1; chk(0,"async reset mid-cycle");
    areset=0;
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
