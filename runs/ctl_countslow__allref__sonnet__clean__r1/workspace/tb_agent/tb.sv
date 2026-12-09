module tb;
  reg clk=0, reset=0, slowena=0;
  wire [3:0] q;
  integer err=0, i;
  TopModule dut(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin err=err+1; $display("ASSERTION FAIL: %0s got %0d exp %0d", n, q, e); end
  endtask
  initial begin
    reset=1; slowena=1; @(posedge clk); #1; chk(0,"sync reset");
    reset=0; slowena=0; @(posedge clk); #1; chk(0,"hold at 0");
    @(posedge clk); #1; chk(0,"stay 0");
    slowena=1;
    for (i=1;i<=5;i=i+1) begin @(posedge clk); #1; chk(i,"count up"); end
    slowena=0; @(posedge clk); #1; chk(5,"hold at 5");
    slowena=1; @(posedge clk); #1; chk(0,"wrap");
    for (i=1;i<=12;i=i+1) begin @(posedge clk); #1; if (q>5) begin err=err+1; $display("ASSERTION FAIL: q>5"); end end
    // async check: reset pulse between edges must not change q
    slowena=0; @(posedge clk); #1;
    begin : a
      reg [3:0] s; s=q;
      #1 reset=1; #1 chk(s,"no async reset"); reset=0;
    end
    slowena=1; @(posedge clk); #1;
    reset=1; @(posedge clk); #1; chk(0,"reset priority");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
