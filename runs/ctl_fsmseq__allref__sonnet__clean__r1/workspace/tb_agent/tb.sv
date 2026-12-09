module tb;
  reg clk=0, reset=1, data=0;
  wire s;
  integer errs=0;
  TopModule dut(.clk(clk),.reset(reset),.data(data),.start_shifting(s));
  always #5 clk=~clk;

  task run(input [31:0] bits, input integer n, input exp, input [127:0] name);
    integer i;
    begin
      reset=1; data=0; @(posedge clk); #1;
      reset=0;
      for (i=n-1;i>=0;i=i-1) begin
        data=bits[i]; @(posedge clk); #1;
      end
      if (s!==exp) begin errs=errs+1; $display("ASSERTION FAIL: %0s exp %b got %b", name, exp, s); end
    end
  endtask

  integer k;
  initial begin
    run(4'b1011,4,1,"1011");
    run(5'b11011,5,1,"11011");
    run(6'b101011,6,1,"101011");
    run(7'b1011011,7,1,"1011011");
    run(4'b1010,4,0,"1010");
    run(4'b1001,4,0,"1001");
    run(4'b0111,4,0,"0111");
    run(4'b1101,4,0,"1101");
    run(8'b10101010,8,0,"1010 repeat");
    run(3'b101,3,0,"101");
    // sticky
    run(4'b1011,4,1,"pre");
    data=0; repeat(5) @(posedge clk); #1;
    if (s!==1) begin errs=errs+1; $display("ASSERTION FAIL: sticky"); end
    // reset clears
    reset=1; @(posedge clk); #1;
    if (s!==0) begin errs=errs+1; $display("ASSERTION FAIL: reset clears"); end
    // reset priority mid-match
    reset=0; data=1; @(posedge clk); data=0; @(posedge clk); data=1; @(posedge clk);
    reset=1; data=1; @(posedge clk); #1; reset=0;
    if (s!==0) begin errs=errs+1; $display("ASSERTION FAIL: reset priority"); end
    // after reset partial match cleared: 1 then (reset) then 1 1 should not detect
    data=1; @(posedge clk); data=1; @(posedge clk); #1;
    if (s!==0) begin errs=errs+1; $display("ASSERTION FAIL: partial cleared"); end
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
