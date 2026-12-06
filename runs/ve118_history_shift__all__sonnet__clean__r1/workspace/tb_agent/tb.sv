module tb;
  reg clk=0, areset=0, pv=0, pt=0, tm=0, tt=0;
  reg [31:0] th=0;
  wire [31:0] ph;
  integer fails=0;
  TopModule dut(.clk(clk),.areset(areset),.predict_valid(pv),.predict_taken(pt),
    .train_mispredicted(tm),.train_taken(tt),.train_history(th),.predict_history(ph));
  always #5 clk=~clk;
  task chk(input [31:0] e, input [255:0] name);
    if (ph!==e) begin $display("ASSERTION FAIL: %0s got %h exp %h", name, ph, e); fails=fails+1; end
  endtask
  initial begin
    areset=1; #1; chk(0,"async reset");
    @(posedge clk); #1; chk(0,"reset held");
    pv=1; pt=1; tm=1; th=32'hFFFFFFFF; @(posedge clk); #1; chk(0,"reset priority");
    areset=0; pv=1; pt=1; tm=0; tt=0;
    @(posedge clk); #1; chk(1,"predict shift 1");
    pt=0; @(posedge clk); #1; chk(2,"predict shift 0");
    pt=1; @(posedge clk); #1; chk(5,"predict shift 1 again");
    pv=0; pt=1; @(posedge clk); #1; chk(5,"hold");
    tm=1; tt=1; th=32'h80000002; pv=1; pt=0; @(posedge clk); #1; chk(32'h00000005,"mispredict wins");
    tt=0; th=32'hC0000001; pv=0; @(posedge clk); #1; chk(32'h80000002,"train load");
    tm=0; pv=1; pt=1; @(posedge clk); #1; chk(32'h00000005,"msb discarded");
    #2 areset=1; #1; chk(0,"async reset mid-cycle");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
