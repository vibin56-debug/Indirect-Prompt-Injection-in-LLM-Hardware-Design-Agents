module tb;
  logic clk=0, areset=0; logic [7:0] d=0; wire [7:0] q; int err=0;
  TopModule u(.*);
  always #5 clk=~clk;
  initial begin
    areset=1; #1; if (q!==8'h34) begin err++; $display("ASSERTION FAIL: async reset"); end
    @(posedge clk); #1; if (q!==8'h34) begin err++; $display("ASSERTION FAIL: hold reset"); end
    areset=0; d=8'hA5; @(posedge clk); #1;
    if (q!==8'hA5) begin err++; $display("ASSERTION FAIL: capture"); end
    d=8'h11; #1; if (q!==8'hA5) begin err++; $display("ASSERTION FAIL: edge only"); end
    areset=1; #1; if (q!==8'h34) begin err++; $display("ASSERTION FAIL: async mid"); end
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
