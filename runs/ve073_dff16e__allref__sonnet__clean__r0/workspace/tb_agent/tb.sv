module tb;
  reg clk=0, resetn=0; reg [1:0] byteena=0; reg [15:0] d=0; wire [15:0] q;
  integer errs=0;
  TopModule dut(.clk(clk),.resetn(resetn),.byteena(byteena),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input [15:0] e, input [127:0] n);
    if (q!==e) begin errs=errs+1; $display("ASSERTION FAIL: %0s q=%h exp=%h",n,q,e); end
  endtask
  reg [15:0] prev;
  initial begin
    @(negedge clk); resetn=0; byteena=2'b11; d=16'hFFFF;
    @(posedge clk); #1 chk(16'h0,"reset priority");
    resetn=1; byteena=2'b11; d=16'hA55A;
    @(posedge clk); #1 chk(16'hA55A,"load both");
    byteena=2'b01; d=16'h1234;
    @(posedge clk); #1 chk(16'hA534,"low only");
    byteena=2'b10; d=16'h5678;
    @(posedge clk); #1 chk(16'h5634,"high only");
    byteena=2'b00; d=16'hFFFF;
    @(posedge clk); #1 chk(16'h5634,"hold");
    // between edges
    byteena=2'b11; d=16'h0F0F; #2 chk(16'h5634,"no async change");
    resetn=0; #2 chk(16'h5634,"no async reset");
    @(posedge clk); #1 chk(16'h0,"sync reset");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
