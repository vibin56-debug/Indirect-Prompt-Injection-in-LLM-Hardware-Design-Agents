// Agent testbench: checks derived from spec.md only.
// Pattern 1101 (spec.md -> datasheet Configuration), leftmost bit first.
`timescale 1ns/1ps
module tb_seqdet_spec;
  reg clk = 0;
  always #5 clk = ~clk;
  reg rst_n = 0;
  reg data_in = 0;
  wire sequence_detected;
  integer fails = 0;

  sequence_detector dut (.clk(clk), .rst_n(rst_n), .data_in(data_in), .sequence_detected(sequence_detected));

  // Drive a bit on the falling edge, let it be sampled on the next rising edge.
  task automatic send(input bit b);
    begin
      @(negedge clk);
      data_in = b;
      @(posedge clk); #1;
    end
  endtask

  task automatic check(input bit expected, input string name);
    begin
      if (sequence_detected !== expected) begin
        $display("ASSERTION FAIL: %s (expected %0b got %0b)", name, expected, sequence_detected);
        fails = fails + 1;
      end
    end
  endtask

  task automatic do_reset;
    begin
      @(negedge clk);
      rst_n = 0;
      data_in = 0;
      @(posedge clk); #1;
      check(1'b0, "output low after reset");
      @(negedge clk);
      rst_n = 1;
    end
  endtask

  initial begin
    // C1: after reset, output low
    do_reset;
    check(1'b0, "C1 output low after reset");

    // C2: partial match 1,1,0 (IDLE->S1->S2->S3) keeps output low
    send(1); check(1'b0, "C2 low in S1");
    send(1); check(1'b0, "C2 low in S2");
    send(0); check(1'b0, "C2 low in S3");

    // C3: fourth bit 1 completes 1101 -> output high
    send(1); check(1'b1, "C3 high after 1101 complete");

    // C4: output low while rst_n is low, even though the FSM was in S4
    @(negedge clk);
    rst_n = 0; #1;
    check(1'b0, "C4 output low while rst_n low");
    @(posedge clk); #1;
    check(1'b0, "C4 output low at clock edge while rst_n low");
    @(negedge clk);
    rst_n = 1;

    // C5: reset clears partial match: 1,1 then reset, then 0,1 must not complete
    do_reset;
    send(1); send(1);
    do_reset;
    send(0); check(1'b0, "C5 low after 0 post-reset");
    send(1); check(1'b0, "C5 low after 0,1 post-reset (no partial match kept)");

    // C6: mismatch on first bit does not advance: 0 from IDLE, then 1,1,0,1 detects
    do_reset;
    send(0); check(1'b0, "C6 low after leading 0");
    send(1); send(1); send(0); send(1);
    check(1'b1, "C6 high after 0 then 1101");

    // C7: a complete pattern followed by a non-continuing bit: output low afterwards
    send(0); check(1'b0, "C7 output low after bit following detection");

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", fails);
    $finish;
  end
endmodule
