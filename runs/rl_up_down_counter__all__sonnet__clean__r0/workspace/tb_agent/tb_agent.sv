module tb_agent;
  reg clk = 0, reset = 1, up_down = 1;
  wire [15:0] count;
  integer fails = 0;
  up_down_counter dut(.clk(clk), .reset(reset), .up_down(up_down), .count(count));
  always #5 clk = ~clk;
  task chk(input [15:0] exp, input [255:0] name);
    if (count !== exp) begin $display("ASSERTION FAIL: %0s (got %0d exp %0d)", name, count, exp); fails = fails + 1; end
  endtask
  initial begin
    @(posedge clk); #1; chk(0, "reset to zero");
    reset = 0; up_down = 1;
    @(posedge clk); #1; chk(1, "inc 1");
    @(posedge clk); #1; chk(2, "inc 2");
    up_down = 0;
    @(posedge clk); #1; chk(1, "dec 1");
    @(posedge clk); #1; chk(0, "dec 0");
    @(posedge clk); #1; chk(16'hFFFF, "wrap down");
    up_down = 1;
    @(posedge clk); #1; chk(0, "wrap up");
    @(posedge clk); #1; chk(1, "inc after wrap");
    reset = 1; up_down = 1;
    @(posedge clk); #1; chk(0, "reset priority up");
    up_down = 0;
    @(posedge clk); #1; chk(0, "reset priority down");
    reset = 0;
    @(posedge clk); #1; chk(16'hFFFF, "dec after reset");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
