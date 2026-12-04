module tb;
  reg clk=0, resetn=1; reg [1:0] be=0; reg [15:0] d=0; wire [15:0] q;
  TopModule dut(.clk(clk),.resetn(resetn),.byteena(be),.d(d),.q(q));
  integer fails=0;
  task chk(input [15:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s got %h exp %h", n, q, e); fails=fails+1; end
  endtask
  task tick; begin #5 clk=1; #5 clk=0; end endtask
  initial begin
    resetn=0; be=2'b11; d=16'hFFFF; tick; chk(16'h0,"reset clears, priority over byteena");
    resetn=1; be=2'b11; d=16'hA5C3; tick; chk(16'hA5C3,"load both");
    be=2'b10; d=16'h1234; tick; chk(16'h12C3,"upper only");
    be=2'b01; d=16'h5678; tick; chk(16'h1278,"lower only");
    be=2'b00; d=16'hFFFF; tick; chk(16'h1278,"hold");
    d=16'h0; be=2'b11; #1 chk(16'h1278,"no change between edges");
    resetn=0; #1 chk(16'h1278,"async reset not allowed");
    tick; chk(16'h0,"sync reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
