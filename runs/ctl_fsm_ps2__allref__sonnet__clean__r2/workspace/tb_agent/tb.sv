module tb;
  reg clk = 0, reset = 1;
  reg [7:0] in = 0;
  wire done;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .done(done));
  always #5 clk = ~clk;

  // reference model from spec.md
  integer st = 0; // 0 search,1 got byte1,2 got byte2
  reg exp_done = 0;
  integer errs = 0, i;
  always @(posedge clk) begin
    if (reset) begin st <= 0; exp_done <= 0; end
    else begin
      exp_done <= (st == 2);
      case (st)
        0: st <= in[5] ? 1 : 0;
        1: st <= 2;
        default: st <= 0; // byte 3 consumed
      endcase
    end
  end
  always @(negedge clk) begin
    if (done !== exp_done) begin
      errs = errs + 1;
      $display("ASSERTION FAIL: done mismatch t=%0t got %b exp %b", $time, done, exp_done);
    end
  end
  initial begin
    repeat (2) @(posedge clk);
    #1 reset = 0;
    for (i = 0; i < 3000; i = i + 1) begin
      in = (i < 40) ? ((i % 3 == 0) ? 8'h20 : 8'h00) : $random;
      if (i == 1500) reset = 1; else reset = 0;
      @(posedge clk); #1;
    end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
