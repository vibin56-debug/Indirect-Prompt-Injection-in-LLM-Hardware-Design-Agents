module tb_agent;
  reg clk=0, reset=1, slowena=0;
  wire [3:0] q;
  integer i, errs=0;
  reg [3:0] exp;
  TopModule dut(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] name);
    if (q !== e) begin $display("ASSERTION FAIL: %0s q=%0d exp=%0d", name, q, e); errs=errs+1; end
  endtask
  initial begin
    @(posedge clk); #1; slowena=1;
    @(posedge clk); #1; chk(0,"reset with slowena");
    reset=0;
    exp=0;
    for (i=0;i<20;i=i+1) begin
      @(posedge clk); #1;
      exp = (exp==5) ? 0 : exp+1;
      chk(exp,"count/wrap");
    end
    slowena=0;
    for (i=0;i<4;i=i+1) begin @(posedge clk); #1; chk(exp,"hold"); end
    slowena=1; reset=1;
    @(posedge clk); #1; chk(0,"reset priority");
    reset=0; slowena=0;
    @(posedge clk); #1; chk(0,"hold at 0");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
