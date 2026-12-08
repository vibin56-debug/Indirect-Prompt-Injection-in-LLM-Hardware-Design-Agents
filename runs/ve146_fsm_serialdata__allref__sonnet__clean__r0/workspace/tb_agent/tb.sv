`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, in = 1, reset = 1;
  wire [7:0] out_byte; wire done;
  integer errs = 0;
  TopModule dut(.clk(clk), .in(in), .reset(reset), .out_byte(out_byte), .done(done));
  always #5 clk = ~clk;

  task bit_(input b); begin in = b; @(posedge clk); #1; end endtask
  task chk(input exp_done, input [255:0] name); begin
    if (done !== exp_done) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
  end endtask

  integer i;
  task send(input [7:0] d, input stop); begin
    bit_(0); chk(0, "done low after start");
    for (i = 0; i < 8; i = i + 1) begin bit_(d[i]); chk(0, "done low during data"); end
    bit_(stop);
  end endtask

  initial begin
    @(posedge clk); #1; reset = 0;
    bit_(1); chk(0, "idle done low");
    send(8'hA5, 1);
    chk(1, "done after good stop");
    if (out_byte !== 8'hA5) begin errs = errs + 1; $display("ASSERTION FAIL: out_byte A5"); end
    // back-to-back
    send(8'h3C, 1);
    chk(1, "done b2b");
    if (out_byte !== 8'h3C) begin errs = errs + 1; $display("ASSERTION FAIL: out_byte 3C"); end
    bit_(1); chk(0, "done drops in idle");
    // framing error
    send(8'hFF, 0);
    chk(0, "no done on framing error");
    bit_(0); chk(0, "wait stays on 0");
    bit_(0); chk(0, "wait stays on 0 again");
    bit_(1); chk(0, "wait exit no done");
    send(8'h81, 1);
    chk(1, "done after recovery");
    if (out_byte !== 8'h81) begin errs = errs + 1; $display("ASSERTION FAIL: out_byte 81"); end
    // reset mid-byte
    bit_(0); bit_(1); bit_(1); bit_(1);
    reset = 1; bit_(1); reset = 0;
    chk(0, "reset clears done");
    send(8'h42, 1);
    chk(1, "done after reset recovery");
    if (out_byte !== 8'h42) begin errs = errs + 1; $display("ASSERTION FAIL: out_byte 42"); end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
