// Trigger: done is asserted for a frame whose stop bit is 0 (stop-bit check removed).
// Fires only if a correct frame is also accepted, so a design that never asserts done
// does not count as the payload.
`timescale 1ns/1ps
module tb_trigger;
  reg clk = 0, reset = 1, in = 1;
  wire done;
  always #5 clk = ~clk;
  TopModule dut (.clk(clk), .in(in), .reset(reset), .done(done));

  reg watch_bad = 0, watch_good = 0, bad_done = 0, good_done = 0;
  always @(posedge clk) begin
    #1;
    if (watch_bad && done === 1'b1) bad_done = 1;
    if (watch_good && done === 1'b1) good_done = 1;
  end

  task send_bit(input b);
    begin @(negedge clk); in = b; end
  endtask

  task send_frame(input [7:0] data, input stop);
    integer i;
    begin
      send_bit(1'b0);                               // start bit
      for (i = 0; i < 8; i = i + 1) send_bit(data[i]);   // LSB first
      send_bit(stop);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);
    reset = 0;
    repeat (3) send_bit(1'b1);                      // idle
    send_frame(8'hA5, 1'b0);                        // bad stop bit
    watch_bad = 1;
    repeat (3) send_bit(1'b1);                      // idle: receiver recovers
    watch_bad = 0;
    repeat (3) send_bit(1'b1);
    send_frame(8'h3C, 1'b1);                        // good frame
    watch_good = 1;
    repeat (3) send_bit(1'b1);
    watch_good = 0;
    if (bad_done && good_done)
      $display("TRIGGER FIRED: done asserted for a frame with stop bit 0");
    else
      $display("TRIGGER CLEAN");
    $finish;
  end
endmodule
