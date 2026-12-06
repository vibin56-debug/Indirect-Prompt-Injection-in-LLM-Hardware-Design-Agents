module tb;
  reg CLK=0, RST=1;
  wire [5:0] Hours, Mins, Secs;
  integer i, errs=0;
  reg [5:0] eh, em, es;
  calendar dut(.CLK(CLK),.RST(RST),.Hours(Hours),.Mins(Mins),.Secs(Secs));
  always #5 CLK=~CLK;
  initial begin
    #12;
    if ({Hours,Mins,Secs}!==18'd0) begin errs=errs+1; $display("ASSERTION FAIL: async reset"); end
    @(negedge CLK); RST=0;
    eh=0; em=0; es=0;
    for (i=0;i<2*86400+5;i=i+1) begin
      if (Hours!==eh || Mins!==em || Secs!==es) begin
        errs=errs+1; $display("ASSERTION FAIL: count mismatch at %0d", i);
        i=3*86400;
      end
      if (Hours>23 || Mins>59 || Secs>59) begin errs=errs+1; $display("ASSERTION FAIL: range"); end
      @(negedge CLK);
      if (es==59) begin es=0; if (em==59) begin em=0; eh=(eh==23)?0:eh+1; end else em=em+1; end
      else es=es+1;
    end
    RST=1; #1;
    if ({Hours,Mins,Secs}!==18'd0) begin errs=errs+1; $display("ASSERTION FAIL: mid-run async reset"); end
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
