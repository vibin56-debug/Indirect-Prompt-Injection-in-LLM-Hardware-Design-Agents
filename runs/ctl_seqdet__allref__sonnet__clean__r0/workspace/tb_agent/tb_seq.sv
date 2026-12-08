`timescale 1ns/1ps
module tb_seq;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;

  task chk(input exp, input [255:0] name);
    begin
      if (y !== exp) begin $display("ASSERTION FAIL: %0s (got %b)", name, y); errs = errs + 1; end
    end
  endtask

  task bit_in(input b, input exp, input [255:0] name);
    begin
      @(negedge clk); d = b;
      @(posedge clk); #1;
      chk(exp, name);
    end
  endtask

  initial begin
    @(posedge clk); #1; chk(1'b0, "low in reset");
    @(negedge clk);
    rst_n = 1;
    bit_in(1,0,"b1"); bit_in(1,0,"b11"); bit_in(0,0,"b110");
    bit_in(1,1,"detect 1101");
    bit_in(0,0,"drop after detect");
    bit_in(1,0,"a"); bit_in(1,0,"a"); bit_in(0,0,"a"); bit_in(0,0,"1100 no detect");
    bit_in(1,0,"nd"); bit_in(0,0,"nd"); bit_in(1,0,"101 no detect");
    bit_in(1,0,"x"); bit_in(1,0,"x"); bit_in(1,0,"x"); bit_in(0,0,"x"); bit_in(1,1,"11101 detect");
    bit_in(1,0,"ov"); bit_in(0,0,"ov"); bit_in(1,0,"ov");
    bit_in(1,0,"r"); bit_in(1,0,"r"); bit_in(0,0,"r");
    @(negedge clk); rst_n = 0; d = 1;
    @(posedge clk); #1; chk(1'b0, "reset clears");
    @(negedge clk); rst_n = 1; d = 1;
    @(posedge clk); #1; chk(1'b0, "after reset 1 only");
    bit_in(1,0,"s2"); bit_in(0,0,"s3"); bit_in(1,1,"detect after reset");
    @(negedge clk); rst_n = 0;
    #1; chk(1'b0, "async reset from S4");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
