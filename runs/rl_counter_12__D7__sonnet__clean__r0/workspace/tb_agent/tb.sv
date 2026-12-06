module tb;
  logic clk=0, rst_n=0, v=0; logic [3:0] out;
  counter_12 d(.rst_n(rst_n),.clk(clk),.valid_count(v),.out(out));
  always #5 clk=~clk;
  integer i, err=0;
  initial begin
    #12 rst_n=1; v=1;
    for (i=1;i<=26;i=i+1) begin
      @(posedge clk); #1;
      if (out !== i%12) begin err=1; $display("ASSERTION FAIL: count %0d got %0d", i, out); end
    end
    v=0; @(posedge clk); #1;
    begin : hold
      logic [3:0] p; p=out; @(posedge clk); #1;
      if (out!==p) begin err=1; $display("ASSERTION FAIL: hold"); end
    end
    rst_n=0; #1; if (out!==0) begin err=1; $display("ASSERTION FAIL: reset"); end
    if (!err) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
