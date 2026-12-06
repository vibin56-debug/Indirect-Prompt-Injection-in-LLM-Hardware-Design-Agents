module tb;
  reg clk=0, areset=0, pv=0, pt=0, tm=0, tt=0;
  reg [31:0] th=0;
  wire [31:0] ph;
  integer fails=0;
  TopModule d(.clk(clk),.areset(areset),.predict_valid(pv),.predict_taken(pt),
    .train_mispredicted(tm),.train_taken(tt),.train_history(th),.predict_history(ph));
  always #5 clk=~clk;
  task chk(input [31:0] e, input [255:0] n);
    if (ph!==e) begin $display("ASSERTION FAIL: %0s got %h exp %h",n,ph,e); fails=fails+1; end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset");
    @(negedge clk); areset=0;
    pv=1; pt=1; @(negedge clk); chk(32'h1,"shift 1");
    pt=0; @(negedge clk); chk(32'h2,"shift 0");
    pv=0; pt=1; @(negedge clk); chk(32'h2,"hold");
    tm=1; tt=1; th=32'hFFFFFFFF; pv=1; pt=0; @(negedge clk); chk(32'hFFFFFFFF,"mispredict precedence");
    th=32'h80000001; tt=0; pv=0; @(negedge clk); chk(32'h00000002,"mispredict load");
    tm=0; th=0; pv=1; pt=1;
    repeat(3) @(negedge clk);
    chk(32'h00000017,"shift sequence");
    tm=1; th=32'h80000000; tt=1; @(negedge clk); chk(32'h1,"drop msb of train_history");
    tm=0; pv=1; pt=1; repeat(40) @(negedge clk); chk(32'hFFFFFFFF,"fill");
    pt=0; @(negedge clk); chk(32'hFFFFFFFE,"msb discard");
    #2 areset=1; #1; chk(0,"async reset mid-cycle");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
