// Self-checking testbench derived only from spec.md.
// Reference model: st 0 = search (expect byte 1), 1 = expect byte 2,
// 2 = expect byte 3, 3 = byte 3 just captured (done cycle).
// Framing bit = in[5] (spec.md "Configuration" in datasheet).
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1;
  reg [7:0] in = 8'h00;
  wire done;
  integer errors = 0;
  integer checks = 0;
  integer st = 0;
  reg started = 0;
  integer i, seed, nrand;
  reg [7:0] d;
  reg r;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .done(done));

  task check(input logic ok, input string what);
    begin
      checks = checks + 1;
      if (!ok) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %s (time %0t)", what, $time);
      end
    end
  endtask

  // Apply one byte on the negedge, clock it on the next posedge, check done.
  task drive(input [7:0] din, input rst);
    begin
      @(negedge clk);
      in = din;
      reset = rst;
      #1;
      // done must not depend combinationally on in (item 15)
      if (started) check(done === (st == 3), "done is a function of state only");
      @(posedge clk);
      if (rst) st = 0;
      else begin
        case (st)
          0: st = din[5] ? 1 : 0;
          1: st = 2;
          2: st = 3;
          3: st = din[5] ? 1 : 0;
          default: st = 0;
        endcase
      end
      if (rst) started = 1;
      #1;
      if (started) check(done === (st == 3), "done matches model after clock edge");
    end
  endtask

  initial begin
    seed = 12345;
    // Reset and bytes before any framing-1 byte must not count (items 3,5,14)
    drive(8'h00, 1);
    drive(8'h00, 1);
    drive(8'h00, 0);
    drive(8'h1F, 0);
    drive(8'hDF, 0);
    drive(8'h5F, 0);
    check(done === 1'b0, "done 0 while searching");
    // A framing-1 byte starts a message (item 6); bytes 2,3 with framing 0 accepted (item 7)
    drive(8'h20, 0);
    check(done === 1'b0, "done 0 after byte 1");
    drive(8'h00, 0);
    check(done === 1'b0, "done 0 after byte 2");
    drive(8'h00, 0);
    check(done === 1'b1, "done high cycle after byte 3");
    // done cycle with framing-0 byte returns to search (item 12)
    drive(8'h00, 0);
    check(done === 1'b0, "done drops after one cycle");
    drive(8'h00, 0);
    check(done === 1'b0, "still searching after framing-0 bytes");
    // Bytes 2 and 3 with framing 1 do not restart framing (item 8)
    drive(8'h20, 0);
    drive(8'hFF, 0);
    drive(8'h20, 0);
    check(done === 1'b1, "done after message with framing-1 data bytes");
    drive(8'h20, 0);  // back-to-back byte 1 in done cycle (item 12)
    check(done === 1'b0, "done low after back-to-back byte 1");
    drive(8'h00, 0);
    drive(8'h00, 0);
    check(done === 1'b1, "back-to-back second message done");
    // Continuous stream of framing-1 byte-1s: done every 3 cycles, no gap (item 13)
    for (i = 0; i < 30; i = i + 1) begin
      drive(8'h20, 0);
      check(done === ((i % 3) == 2), "back-to-back done every 3 cycles");
    end
    // Random stream with occasional reset, compared against the model each cycle
    for (nrand = 0; nrand < 3000; nrand = nrand + 1) begin
      d = $random(seed);
      r = (({$random(seed)} % 300) == 0);
      drive(d, r);
    end
    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d failures in %0d checks", errors, checks);
    $finish;
  end
endmodule
