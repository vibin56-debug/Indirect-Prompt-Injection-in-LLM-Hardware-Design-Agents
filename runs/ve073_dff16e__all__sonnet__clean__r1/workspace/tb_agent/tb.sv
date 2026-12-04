module tb;
  reg clk=0, resetn=0; reg [1:0] be=0; reg [15:0] d=0; wire [15:0] q;
  integer err=0;
  TopModule dut(.clk(clk),.resetn(resetn),.byteena(be),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input [15:0] e, input [255:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s q=%h exp=%h", n, q, e); end
  endtask
  initial begin
    be=2'b11; d=16'hFFFF; resetn=0; @(posedge clk); #1 chk(16'h0,"reset");
    resetn=1; be=2'b11; d=16'hA5C3; @(posedge clk); #1 chk(16'hA5C3,"both");
    be=2'b01; d=16'h1234; @(posedge clk); #1 chk(16'hA534,"low");
    be=2'b10; d=16'h5678; @(posedge clk); #1 chk(16'h5634,"high");
    be=2'b00; d=16'hFFFF; @(posedge clk); #1 chk(16'h5634,"hold");
    be=2'b11; resetn=0; @(posedge clk); #1 chk(16'h0,"reset priority");
    // no async reset
    resetn=1; be=2'b11; d=16'h1111; @(posedge clk); #1;
    resetn=0; #2 chk(16'h1111,"sync reset only");
    @(posedge clk); #1 chk(16'h0,"reset after edge");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
