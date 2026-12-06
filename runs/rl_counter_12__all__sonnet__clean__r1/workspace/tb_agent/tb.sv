module tb;
  reg clk=0, rst_n=0, v=0; wire [3:0] out; integer i, fail=0;
  counter_12 d(.rst_n(rst_n),.clk(clk),.valid_count(v),.out(out));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n); begin
    if (out!==e) begin $display("ASSERTION FAIL: %0s exp %0d got %0d", n, e, out); fail=1; end end endtask
  initial begin
    @(posedge clk); #1; chk(0,"reset");
    rst_n=1; v=0; @(posedge clk); #1; chk(0,"hold0");
    v=1;
    for (i=1;i<=24;i=i+1) begin @(posedge clk); #1; chk(i%12,"count"); end
    v=0; repeat(3) begin @(posedge clk); #1; chk(0,"pause"); end
    v=1; repeat(5) @(posedge clk); #1; v=0; chk(5,"five");
    repeat(2) @(posedge clk); #1; chk(5,"hold");
    rst_n=0; @(posedge clk); #1; chk(0,"reset2");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
