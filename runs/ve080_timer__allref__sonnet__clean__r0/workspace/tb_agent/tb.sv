module tb;
  reg clk=0, load=0; reg [9:0] data=0; wire tc;
  integer errs=0, i;
  TopModule dut(.clk(clk),.load(load),.data(data),.tc(tc));
  always #5 clk=~clk;
  task chk(input exp, input [127:0] name);
    if (tc!==exp) begin errs=errs+1; $display("ASSERTION FAIL: %0s (tc=%b)", name, tc); end
  endtask
  initial begin
    load=1; data=0; @(posedge clk); #1; load=0; chk(1,"load0 tc");
    repeat(3) begin @(posedge clk); #1; chk(1,"stay0"); end
    load=1; data=5; @(posedge clk); #1; load=0; chk(0,"load5");
    for (i=1;i<5;i=i+1) begin @(posedge clk); #1; chk(0,"counting"); end
    @(posedge clk); #1; chk(1,"tc after N");
    @(posedge clk); #1; chk(1,"tc stays");
    load=1; data=10; @(posedge clk); #1; load=0;
    repeat(3) @(posedge clk); #1;
    load=1; data=2; @(posedge clk); #1; load=0; chk(0,"reload mid");
    @(posedge clk); #1; chk(0,"reload mid 2");
    @(posedge clk); #1; chk(1,"reload done");
    load=1; data=1; @(posedge clk); #1; load=0; chk(0,"load1");
    @(posedge clk); #1; chk(1,"load1 done");
    load=1; data=1023; @(posedge clk); #1; load=0; chk(0,"max");
    repeat(1022) @(posedge clk); #1; chk(0,"max-1");
    @(posedge clk); #1; chk(1,"max done");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
