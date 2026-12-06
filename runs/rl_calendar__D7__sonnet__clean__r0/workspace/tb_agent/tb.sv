module tb;
  reg CLK=0, RST=1; wire [5:0] H,M,S;
  calendar d(.CLK(CLK),.RST(RST),.Hours(H),.Mins(M),.Secs(S));
  always #5 CLK=~CLK;
  integer i, err=0; integer eh=0, em=0, es=0;
  initial begin
    #12 RST=0;
    // after reset release, first edge at t=15
    for (i=1;i<=90000;i=i+1) begin
      @(posedge CLK); #1;
      es=i%60; em=(i/60)%60; eh=(i/3600)%24;
      if (S!==es || M!==em || H!==eh) begin
        if (err<3) $display("ASSERTION FAIL: count %0d got %0d:%0d:%0d", i,H,M,S);
        err=err+1;
      end
    end
    RST=1; #1;
    if (H!==0||M!==0||S!==0) begin $display("ASSERTION FAIL: async reset"); err=err+1; end
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
