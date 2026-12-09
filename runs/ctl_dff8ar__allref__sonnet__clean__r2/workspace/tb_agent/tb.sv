module tb_agent;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer err=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input [7:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%h exp=%h", n, q, e); err=err+1; end
  endtask
  initial begin
    #1 areset=1; #1 chk(8'h34,"async reset immediate");
    d=8'hAA; @(posedge clk); #1 chk(8'h34,"reset holds at clk");
    @(negedge clk); areset=0; #1 chk(8'h34,"hold after deassert");
    @(posedge clk); #1 chk(8'hAA,"capture d");
    d=8'h55; #2 chk(8'hAA,"hold between edges");
    @(posedge clk); #1 chk(8'h55,"capture d 2");
    #1 areset=1; #1 chk(8'h34,"async reset mid-cycle");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
