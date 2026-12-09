`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset = 1; reg [7:0] in = 0; wire done;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .done(done));
  integer errs = 0, i;
  // reference model
  integer st = 0; reg exp_done = 0;
  always @(posedge clk) begin
    if (reset) begin st <= 0; exp_done <= 0; end
    else begin
      exp_done <= (st == 2);
      case (st)
        0, 3: st <= in[5] ? 1 : 0;
        1: st <= 2;
        2: st <= 3;
      endcase
    end
  end
  initial begin
    repeat (2) @(negedge clk);
    reset = 0;
    for (i = 0; i < 2000; i = i + 1) begin
      @(negedge clk);
      in = $random;
      reset = ($random % 40) == 0;
      if (i < 30) in[5] = 1;  // back-to-back stretch
      @(posedge clk); #1;
      if (done !== exp_done) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: done mismatch cycle %0d", i);
      end
    end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
