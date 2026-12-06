module tb;
  reg clk=0, reset=1; reg [31:0] in=0; wire [31:0] out;
  integer errs=0;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.out(out));
  always #5 clk=~clk;
  task chk(input [31:0] exp, input [255:0] name);
    if (out!==exp) begin $display("ASSERTION FAIL: %0s got %h exp %h",name,out,exp); errs=errs+1; end
  endtask
  initial begin
    in=0; @(posedge clk); @(posedge clk); #1 chk(0,"reset clears");
    reset=0; @(posedge clk); #1 chk(0,"0->0 no set");
    in=32'hFFFFFFFF; @(posedge clk); #1 chk(0,"0->1 no set");
    @(posedge clk); #1 chk(0,"1->1 no set");
    in=32'hFFFFFFFE; @(posedge clk); #1 chk(32'h1,"bit0 falling");
    in=32'h0000FFF0; @(posedge clk); #1 chk(32'hFFFF000F,"multi falling");
    in=32'hFFFFFFFF; @(posedge clk); #1 chk(32'hFFFF000F,"sticky");
    in=0; @(posedge clk); #1 chk(32'hFFFFFFFF,"all captured");
    reset=1; in=32'hFFFFFFFF; @(posedge clk); #1 chk(0,"reset clears 2");
    in=0; @(posedge clk); #1 chk(0,"reset priority over fall");
    reset=0; in=32'h0; @(posedge clk); #1 chk(0,"stays 0");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
