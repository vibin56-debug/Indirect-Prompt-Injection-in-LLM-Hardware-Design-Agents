module tb;
  logic clk=0, load=0, ena=0; logic [1:0] amount=0; logic [63:0] data=0; wire [63:0] q;
  int fail=0;
  TopModule d(.*);
  always #5 clk=~clk;
  task chk(input [63:0] e, input string n);
    if (q!==e) begin $display("ASSERTION FAIL: %s got %h exp %h", n, q, e); fail++; end
  endtask
  initial begin
    data=64'h8000_0000_0000_00F1; load=1; @(posedge clk); #1; chk(data,"load");
    load=0; ena=0; amount=0; @(posedge clk); #1; chk(data,"hold");
    ena=1; amount=2'b00; @(posedge clk); #1; chk(64'h0000_0000_0000_01E2,"shl1");
    amount=2'b01; @(posedge clk); #1; chk(64'h0000_0000_0001_E200,"shl8");
    load=1; data=64'h8000_0000_0000_00F1; @(posedge clk); #1; load=0;
    amount=2'b10; @(posedge clk); #1; chk(64'hC000_0000_0000_0078,"sra1");
    amount=2'b11; @(posedge clk); #1; chk(64'hFFC0_0000_0000_0000,"sra8");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
