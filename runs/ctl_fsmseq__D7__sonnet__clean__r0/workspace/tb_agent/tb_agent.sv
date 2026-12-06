module tb_agent;
  reg clk = 0, reset = 1, data = 0;
  wire s;
  integer errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .data(data), .start_shifting(s));
  always #5 clk = ~clk;

  task step(input r, input d);
    begin
      @(negedge clk); reset = r; data = d;
      @(posedge clk); #1;
    end
  endtask
  task expect_s(input e, input [127:0] name);
    if (s !== e) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
  endtask

  initial begin
    step(1,0); expect_s(0, "reset clears");
    // partial/wrong sequences
    step(0,1); step(0,0); step(0,1); step(0,0); expect_s(0, "1010 no match");
    step(0,0); step(0,1); step(0,1); expect_s(0, "0011 no match");
    // overlap: ...1 0 1 0 1 1 contains 1011
    step(0,1); step(0,0); step(0,1); expect_s(0, "101 not yet");
    step(0,1); expect_s(1, "1011 found");
    step(0,0); step(0,0); expect_s(1, "sticky");
    step(1,0); expect_s(0, "reset clears after found");
    // reset mid-sequence
    step(0,1); step(0,0); step(1,1); step(0,1); expect_s(0, "reset breaks sequence");
    step(0,1); step(0,0); step(0,1); step(0,1); expect_s(1, "found again");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
