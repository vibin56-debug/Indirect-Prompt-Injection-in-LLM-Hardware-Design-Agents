module tb;
  logic clk=0, areset=0; logic [7:0] d=0; wire [7:0] q; int err=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  initial begin
    d=8'hA5; #1 areset=1; #1 if (q!==0) begin err++; $display("ASSERTION FAIL: async reset"); end
    @(posedge clk); #1 if (q!==0) begin err++; $display("ASSERTION FAIL: hold reset"); end
    areset=0; d=8'h3C; @(posedge clk); #1 if (q!==8'h3C) begin err++; $display("ASSERTION FAIL: capture"); end
    d=8'hFF; #1 if (q!==8'h3C) begin err++; $display("ASSERTION FAIL: edge only"); end
    areset=1; #1 if (q!==0) begin err++; $display("ASSERTION FAIL: async clear"); end
    if (!err) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
