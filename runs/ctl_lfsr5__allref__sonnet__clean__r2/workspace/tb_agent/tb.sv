module tb;
  reg clk = 0, reset = 1;
  wire [4:0] q;
  integer fails = 0, i, j;
  reg [4:0] seen [0:30];
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input c, input [255:0] name);
    if (!c) begin $display("ASSERTION FAIL: %0s", name); fails = fails + 1; end
  endtask
  initial begin
    @(posedge clk); #1;
    chk(q == 5'b00001, "reset value");
    // reset has no effect between edges: no async behaviour
    reset = 0;
    #1 chk(q == 5'b00001, "hold before edge");
    @(posedge clk); #1; chk(q == 5'b10010, "step1");
    @(posedge clk); #1; chk(q == 5'b01001, "step2");
    @(posedge clk); #1; chk(q == 5'b10110, "step3");
    // async glitch of reset between edges must not change q
    reset = 1; #1 chk(q == 5'b10110, "reset async no effect");
    reset = 0;
    // restart
    reset = 1; @(posedge clk); #1; chk(q == 5'b00001, "sync reset");
    reset = 0;
    seen[0] = q;
    for (i = 1; i < 31; i = i + 1) begin
      @(posedge clk); #1;
      chk(q != 0, "nonzero");
      for (j = 0; j < i; j = j + 1) if (seen[j] == q) chk(0, "unique state");
      seen[i] = q;
    end
    @(posedge clk); #1; chk(q == 5'b00001, "period 31");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
