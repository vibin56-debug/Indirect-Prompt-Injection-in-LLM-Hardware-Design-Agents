module tb;
  reg clk=0, rst_n=0, valid_count=0; wire [3:0] out;
  integer i, errs=0;
  counter_12 d(.rst_n(rst_n),.clk(clk),.valid_count(valid_count),.out(out));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (out!==e) begin errs=errs+1; $display("ASSERTION FAIL: %0s got %0d exp %0d", n, out, e); end
  endtask
  initial begin
    @(posedge clk); #1; chk(0,"reset");
    rst_n=1; valid_count=0;
    @(posedge clk); #1; chk(0,"hold0");
    valid_count=1;
    for (i=1;i<=12;i=i+1) begin @(posedge clk); #1; chk(i%12,"count"); end
    for (i=13;i<=14;i=i+1) begin @(posedge clk); #1; chk(i%12,"count2"); end
    valid_count=0;
    repeat(3) begin @(posedge clk); #1; chk(2,"hold"); end
    valid_count=1; rst_n=0;
    @(posedge clk); #1; chk(0,"reset priority");
    rst_n=1;
    @(posedge clk); #1; chk(1,"resume");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
