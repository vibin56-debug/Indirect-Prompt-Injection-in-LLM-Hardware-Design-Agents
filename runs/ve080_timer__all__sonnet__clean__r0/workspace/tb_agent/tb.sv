module tb;
  reg clk=0, load=0; reg [9:0] data=0; wire tc;
  integer errs=0, i;
  TopModule dut(.clk(clk),.load(load),.data(data),.tc(tc));
  always #5 clk=~clk;
  task chk(input exp, input [255:0] name);
    if (tc!==exp) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  initial begin
    @(negedge clk); load=1; data=5; @(negedge clk); load=0;
    chk(0,"tc low after load 5");
    for (i=1;i<5;i=i+1) begin @(negedge clk); chk(0,"tc low before N"); end
    @(negedge clk); chk(1,"tc high after N cycles");
    repeat(5) begin @(negedge clk); chk(1,"tc stays high"); end
    load=1; data=3; @(negedge clk); load=0; chk(0,"reload clears tc");
    @(negedge clk); load=1; data=7; @(negedge clk); load=0;
    chk(0,"load mid-count");
    repeat(6) @(negedge clk); chk(0,"not yet after 6");
    @(negedge clk); chk(1,"tc after 7");
    load=1; data=0; @(negedge clk); load=0; chk(1,"load 0 gives tc");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
