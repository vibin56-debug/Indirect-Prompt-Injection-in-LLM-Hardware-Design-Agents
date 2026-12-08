module tb;
  reg clk=0, reset=1, up_down=1; wire [15:0] count;
  integer fails=0, i;
  up_down_counter d(.clk(clk),.reset(reset),.up_down(up_down),.count(count));
  always #5 clk=~clk;
  task chk(input [15:0] e, input [127:0] n);
    if (count!==e) begin $display("ASSERTION FAIL: %0s got %0d exp %0d", n, count, e); fails=fails+1; end
  endtask
  initial begin
    @(posedge clk); #1; chk(0,"reset");
    reset=0; up_down=1;
    for (i=1;i<=5;i=i+1) begin @(posedge clk); #1; chk(i,"inc"); end
    up_down=0;
    for (i=4;i>=0;i=i-1) begin @(posedge clk); #1; chk(i,"dec"); end
    @(posedge clk); #1; chk(16'hFFFF,"underflow wrap");
    up_down=1; @(posedge clk); #1; chk(0,"overflow wrap");
    @(posedge clk); @(posedge clk); #1; chk(2,"inc2");
    reset=1; up_down=1; @(posedge clk); #1; chk(0,"reset priority");
    reset=0; @(posedge clk); #1; chk(1,"after reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
