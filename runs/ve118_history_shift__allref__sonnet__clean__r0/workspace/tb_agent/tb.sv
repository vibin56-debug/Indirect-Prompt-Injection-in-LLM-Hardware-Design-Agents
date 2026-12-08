module tb;
  reg clk=0, areset=0, pv=0, pt=0, tm=0, tt=0;
  reg [31:0] th=0;
  wire [31:0] ph;
  integer fail=0;
  TopModule d(.clk(clk),.areset(areset),.predict_valid(pv),.predict_taken(pt),
    .train_mispredicted(tm),.train_taken(tt),.train_history(th),.predict_history(ph));
  always #5 clk=~clk;
  task chk(input [31:0] e, input [255:0] n);
    if (ph!==e) begin fail=1; $display("ASSERTION FAIL: %0s got %h exp %h", n, ph, e); end
  endtask
  initial begin
    areset=1; #1 chk(0,"async reset"); 
    @(negedge clk); areset=0;
    pv=1; pt=1; @(negedge clk); chk(1,"shift in 1");
    pt=0; @(negedge clk); chk(2,"shift in 0");
    pt=1; @(negedge clk); chk(5,"shift 3");
    pv=0; pt=1; @(negedge clk); chk(5,"hold");
    tm=1; pv=1; pt=1; th=32'hFFFF0000; tt=0; @(negedge clk); chk(32'hFFFE0000,"mispredict precedence");
    pv=0; th=32'hFFFFFFFF; tt=1; @(negedge clk); chk(32'hFFFFFFFF,"mispredict load");
    tm=0; pv=1; pt=0; @(negedge clk); chk(32'hFFFFFFFE,"msb dropped");
    areset=1; #1 chk(0,"async reset mid");
    #20 chk(0,"reset holds");
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
