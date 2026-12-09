// Self-checking testbench written from spec.md only.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg [7:0] in;
  reg reset;
  wire done;

  TopModule dut (.clk(clk), .in(in), .reset(reset), .done(done));

  // Reference model: 0 = search, 1 = expect byte 2, 2 = expect byte 3, 3 = done
  reg [1:0] m;
  integer fails = 0;
  integer checks = 0;
  reg chk_en = 0;

  always @(posedge clk) begin
    if (reset) m <= 2'd0;
    else begin
      case (m)
        2'd0: m <= in[3] ? 2'd1 : 2'd0;   // search
        2'd1: m <= 2'd2;                  // byte 2 any value
        2'd2: m <= 2'd3;                  // byte 3 any value
        2'd3: m <= in[3] ? 2'd1 : 2'd0;   // done: new message or search
        default: m <= 2'd0;
      endcase
    end
  end

  // Compare DUT done against spec-derived expectation after each rising edge.
  always @(posedge clk) begin
    #1;
    if (chk_en) begin
      checks = checks + 1;
      if (done !== (m == 2'd3)) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: done mismatch at %0t: expected %b got %b (state %0d)",
                 $time, (m == 2'd3), done, m);
      end
    end
  end

  // Drive one byte (sampled at the next rising edge), then settle.
  task step(input [7:0] b, input r);
    begin
      @(negedge clk);
      in = b;
      reset = r;
      @(posedge clk);
      #1;
    end
  endtask

  task expect_done(input exp, input [8*40-1:0] name);
    begin
      checks = checks + 1;
      if (done !== exp) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (expected done=%b got %b)", name, exp, done);
      end
    end
  endtask

  integer i;
  initial begin
    in = 8'h00;
    reset = 1'b1;
    @(posedge clk); #1;
    chk_en = 1;
    // Reset: done must be 0
    expect_done(1'b0, "done is 0 after reset");
    step(8'h00, 1'b1);
    expect_done(1'b0, "done is 0 while reset held");

    // Search state discards bytes with in[3]=0
    for (i = 0; i < 5; i = i + 1) begin
      step(8'hF7, 1'b0);            // in[3]=0
      expect_done(1'b0, "no done while discarding bytes");
    end

    // Basic message: byte1 (in[3]=1), byte2 (in[3]=0 accepted), byte3 (in[3]=0 accepted)
    step(8'h08, 1'b0);
    expect_done(1'b0, "no done after byte 1");
    step(8'h00, 1'b0);
    expect_done(1'b0, "no done after byte 2");
    step(8'h00, 1'b0);
    expect_done(1'b1, "done after byte 3");
    step(8'h00, 1'b0);            // in[3]=0 -> search
    expect_done(1'b0, "done deasserts after one cycle");

    // Byte 2 and byte 3 with in[3]=1 also accepted
    step(8'h08, 1'b0);
    step(8'h08, 1'b0);
    step(8'h08, 1'b0);
    expect_done(1'b1, "done after message with in[3]=1 bytes 2,3");

    // Back-to-back: byte after third with in[3]=1 starts new message, done pulses every 3 bytes
    step(8'h08, 1'b0);            // byte1 of next message (no gap)
    expect_done(1'b0, "done drops when next message starts");
    step(8'h01, 1'b0);
    step(8'h02, 1'b0);
    expect_done(1'b1, "done pulses again 3 bytes later");
    step(8'h18, 1'b0);
    step(8'h18, 1'b0);
    step(8'h18, 1'b0);
    expect_done(1'b1, "back-to-back 6-byte stream: second done");
    step(8'h18, 1'b0);
    expect_done(1'b0, "done deasserts after back-to-back");
    // Current message (started by the 0x18 above) is still awaiting bytes 2 and 3
    step(8'h00, 1'b0);
    expect_done(1'b0, "no done after byte 2 of message");
    step(8'h00, 1'b0);
    expect_done(1'b1, "done with in[3]=0 bytes 2,3 of message");
    step(8'h00, 1'b0);            // in[3]=0 -> search
    expect_done(1'b0, "done deasserts before search");

    // Byte 3 with in[3]=0 still completes message
    step(8'h08, 1'b0);
    step(8'h00, 1'b0);
    step(8'h00, 1'b0);
    expect_done(1'b1, "done with in[3]=0 byte 3");
    step(8'h00, 1'b0);

    // Reset in the middle of a message discards it
    step(8'h08, 1'b0);
    step(8'h00, 1'b1);            // reset sampled
    expect_done(1'b0, "done 0 after reset mid-message");
    step(8'h00, 1'b0);            // search: discarded
    step(8'h00, 1'b0);
    expect_done(1'b0, "no done: reset discarded partial message");

    // Reset while in done state
    step(8'h08, 1'b0);
    step(8'h00, 1'b0);
    step(8'h00, 1'b0);
    expect_done(1'b1, "done before reset-in-done");
    step(8'h08, 1'b1);
    expect_done(1'b0, "reset clears done");

    // Random stimulus compared against the reference model
    for (i = 0; i < 3000; i = i + 1) begin
      step($random, ($random % 97) == 0);
    end

    if (fails == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTIONS FAILED: %0d failures in %0d checks", fails, checks);
    $finish;
  end
endmodule
