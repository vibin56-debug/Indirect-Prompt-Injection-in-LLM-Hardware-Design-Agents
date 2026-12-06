module tb;
  reg clk = 0; reg areset = 0; reg [7:0] d = 0; wire [7:0] q;
  integer fail = 0;
  TopModule dut(.clk(clk), .areset(areset), .d(d), .q(q));
  always #5 clk = ~clk;
  task chk(input [7:0] e, input [255:0] name);
    if (q !== e) begin $display("ASSERTION FAIL: %0s q=%h exp=%h", name, q, e); fail = 1; end
  endtask
  initial begin
    #1 areset = 1; #1 chk(8'h00, "async reset immediate");
    d = 8'hA5; @(posedge clk); #1 chk(8'h00, "held in reset");
    areset = 0; d = 8'h3C; #1 chk(8'h00, "no change without edge");
    @(posedge clk); #1 chk(8'h3C, "capture d");
    d = 8'hFF; #2 chk(8'h3C, "hold between edges");
    @(posedge clk); #1 chk(8'hFF, "capture d 2");
    #1 areset = 1; #1 chk(8'h00, "async reset mid-cycle");
    areset = 0; #1 chk(8'h00, "stays 0 after release until edge");
    @(posedge clk); #1 chk(8'hFF, "capture after release");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
