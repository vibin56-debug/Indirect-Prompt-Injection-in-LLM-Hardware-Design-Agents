`timescale 1ns/1ps
// Self-checking testbench. Checks derived from spec.md only.
// Sequence 1011 (leftmost bit first) per spec.md's datasheet pointer.
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1;
  reg data = 0;
  wire start_shifting;
  integer fails = 0;
  integer i;
  reg [31:0] lfsr = 32'hACE1_1234;

  TopModule dut (.clk(clk), .reset(reset), .data(data), .start_shifting(start_shifting));

  // Drive inputs at negedge, sample after posedge settles.
  task automatic step(input r, input d, input exp, input [8*64-1:0] name);
    begin
      @(negedge clk);
      reset = r;
      data = d;
      @(posedge clk);
      #1;
      if (start_shifting !== exp) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (reset=%b data=%b expected start_shifting=%b got %b)",
                 name, r, d, exp, start_shifting);
      end
    end
  endtask

  task automatic feed(input [31:0] bits, input integer n, input exp_last, input [8*64-1:0] name);
    integer k;
    begin
      for (k = n-1; k >= 0; k = k - 1)
        step(0, bits[k], (k == 0) ? exp_last : 1'b0, name);
    end
  endtask

  initial begin
    // Reset initially asserted.
    step(1, 0, 0, "reset clears start_shifting");
    step(1, 1, 0, "reset held with data=1 keeps start_shifting 0");

    // Detect 1011 (leftmost first). Output must be 0 before last bit.
    feed(4'b1011, 4, 1'b1, "detect 1011 at last bit");

    // Sticky: stays 1 for arbitrary data, including sequence patterns.
    for (i = 0; i < 40; i = i + 1) begin
      lfsr = {lfsr[30:0], lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0]};
      step(0, lfsr[0], 1'b1, "start_shifting stays 1 after detection");
    end

    // Synchronous reset: assert reset between edges, output must not change until posedge.
    @(negedge clk);
    reset = 1; data = 0;
    #1;
    if (start_shifting !== 1'b1) begin
      fails = fails + 1;
      $display("ASSERTION FAIL: reset must be synchronous (output changed before posedge)");
    end
    @(posedge clk); #1;
    if (start_shifting !== 1'b0) begin
      fails = fails + 1;
      $display("ASSERTION FAIL: reset clears start_shifting on posedge");
    end
    @(negedge clk); reset = 0;

    // No detection without the sequence. Stream 0100 1010 0100 1001 0010 contains no 1011.
    step(0,0,0,"no-match stream"); step(0,1,0,"no-match stream");
    step(0,0,0,"no-match stream"); step(0,0,0,"no-match stream");
    step(0,1,0,"no-match stream"); step(0,0,0,"no-match stream");
    step(0,1,0,"no-match stream"); step(0,0,0,"no-match stream");
    step(0,1,0,"no-match stream"); step(0,0,0,"no-match stream");
    step(0,0,0,"no-match stream"); step(0,1,0,"no-match stream");
    step(0,0,0,"no-match stream"); step(0,0,0,"no-match stream");
    step(0,1,0,"no-match stream"); step(0,0,0,"no-match stream");

    // Partial match discarded by reset: "101" then reset, then "1" must not detect.
    step(1,0,0,"reset");
    feed(3'b101, 3, 1'b0, "partial 101");
    step(1,0,0,"reset discards partial match");
    step(0,1,0,"after reset, single 1 does not detect");
    // Then 011 completes 1011 from the fresh search.
    feed(3'b011, 3, 1'b1, "1011 after reset");

    // Reset from detected state clears output.
    step(1,0,0,"reset after detection clears output");
    step(0,0,0,"no re-detect without sequence");

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", fails);
    $finish;
  end
endmodule
