module tb;
  reg clk=0, reset=1; reg [31:0] in=0; wire [31:0] out;
  integer fails=0;
  TopModule d(.clk(clk),.reset(reset),.in(in),.out(out));
  always #5 clk=~clk;
  task chk(input [31:0] e, input [127:0] n);
    if (out!==e) begin $display("ASSERTION FAIL: %0s got %h exp %h",n,out,e); fails=fails+1; end
  endtask
  initial begin
    @(negedge clk); @(negedge clk); chk(0,"reset");
    reset=0; in=32'hFFFFFFFF; @(negedge clk); chk(0,"steady1/rise");
    in=32'hFFFFFFFE; @(negedge clk); chk(32'h1,"fall bit0");
    in=32'hFFFFFFFF; @(negedge clk); chk(32'h1,"sticky after rise");
    in=32'h0; @(negedge clk); chk(32'hFFFFFFFF,"all fall");
    reset=1; @(negedge clk); chk(0,"reset clears");
    in=0; reset=0; @(negedge clk); @(negedge clk); chk(0,"steady0");
    in=32'h5; @(negedge clk); chk(0,"rise only");
    in=32'h4; @(negedge clk); chk(32'h1,"bit0 only");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
