`timescale 1ns/1ps
// Self-checking testbench derived from spec.md.
// FB is the framing bit index given by spec R5 (datasheet "Configuration": in[5]).
module tb_agent;
  localparam FB = 5;
  localparam [1:0] S_SEARCH = 2'd0, S_W2 = 2'd1, S_W3 = 2'd2, S_DONE = 2'd3;

  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg [7:0] in = 8'h00;
  reg reset = 1'b1;
  wire done;
  integer fails = 0, checks = 0, i;
  reg started = 1'b0;
  reg [1:0] rs = S_SEARCH;   // reference model state

  TopModule dut (.clk(clk), .reset(reset), .in(in), .done(done));

  // Reference model built only from spec.md transitions.
  always @(posedge clk) begin
    if (reset) begin
      rs <= S_SEARCH;
      started <= 1'b1;
    end else begin
      case (rs)
        S_SEARCH: rs <= in[FB] ? S_W2 : S_SEARCH;   // R6, R7
        S_W2:     rs <= S_W3;                       // R8
        S_W3:     rs <= S_DONE;                     // R9
        default:  rs <= in[FB] ? S_W2 : S_SEARCH;   // R11
      endcase
    end
  end

  task fail_chk(input [8*64-1:0] name);
    begin
      fails = fails + 1;
      $display("ASSERTION FAIL: %0s", name);
    end
  endtask

  // R10, R12: done must equal (state == done state) after every edge.
  always @(posedge clk) begin
    #1;
    if (started) begin
      checks = checks + 1;
      if (done !== (rs == S_DONE)) fail_chk("R10/R12: done does not match done state");
    end
  end

  // Drive one byte on the next edge and check done after it.
  task send(input [7:0] b, input r, input ed, input [8*64-1:0] name);
    begin
      @(negedge clk);
      in = b;
      reset = r;
      @(posedge clk);
      #2;
      if (done !== ed) fail_chk(name);
    end
  endtask

  initial begin
    // R4: reset state, done 0 after reset edge
    reset = 1'b1; in = 8'h00;
    @(posedge clk); #2;
    if (done !== 1'b0) fail_chk("R4: done must be 0 after reset");

    // R6: F=0 bytes are discarded in search state
    send(8'h00, 0, 0, "R6: F=0 byte discarded in search");
    send(8'hDF, 0, 0, "R6: F=0 byte (bit5=0, other bits set) discarded");

    // R7, R8, R9, R10: F=1 starts message; bytes 2,3 accepted unconditionally
    send(8'h20, 0, 0, "R7: F=1 byte1 accepted, done 0");
    send(8'h00, 0, 0, "R8: byte2 with F=0 accepted, done 0");
    send(8'h00, 0, 1, "R9/R10: done after byte3");

    // R11: F=0 in done state -> search, done 0
    send(8'h00, 0, 0, "R11: F=0 in done state -> search, done 0");

    // R11: F=1 in done state -> byte1 of next message (back-to-back)
    send(8'h20, 0, 0, "R11: F=1 in done state is byte1, done 0");
    send(8'h20, 0, 0, "R14: byte2 with F=1 accepted, done 0");
    send(8'h20, 0, 1, "R9/R10: byte3 with F=1 accepted, done 1");
    send(8'h20, 0, 0, "R11: F=1 in done -> byte1, done 0");
    send(8'h00, 0, 0, "R8: byte2 F=0, done 0");
    send(8'h00, 0, 1, "R10: back-to-back message done");
    send(8'h00, 0, 0, "R11: F=0 in done -> search");

    // R15: F=0, F=1, any, any, F=0
    send(8'h00, 0, 0, "R15: leading F=0 ignored");
    send(8'h20, 0, 0, "R15: F=1 byte1");
    send(8'h80, 0, 0, "R15: any byte2 (F=0), done 0");
    send(8'h00, 0, 1, "R15: done=1 after second any");
    send(8'h00, 0, 0, "R15: done=0 afterward (F=0)");

    // R14: byte2/byte3 with F=0 and F=1 behave the same
    send(8'h20, 0, 0, "R14: byte1");
    send(8'h20, 0, 0, "R14: byte2 F=1");
    send(8'h20, 0, 1, "R14: byte3 F=1 -> done");
    send(8'h00, 0, 0, "R14: after done, F=0 -> search");

    // R3: reset must be synchronous. Get to done state, then assert reset mid-cycle.
    send(8'h20, 0, 0, "setup byte1");
    send(8'h00, 0, 0, "setup byte2");
    send(8'h00, 0, 1, "setup byte3 -> done");
    @(negedge clk);
    in = 8'h00;
    reset = 1'b1;
    #1;
    if (done !== 1'b1) fail_chk("R3: reset must not act asynchronously");
    @(posedge clk);
    #2;
    if (done !== 1'b0) fail_chk("R4: done 0 in cycle after reset");
    reset = 1'b0;

    // R4: reset with F=1 on the reset edge is not consumed; search state follows
    send(8'h20, 1, 0, "R4: reset edge with F=1, done 0");
    send(8'h00, 0, 0, "R4: search state after reset (byte not F=1)");
    send(8'h00, 0, 0, "R4: no message started by reset-edge byte");
    send(8'h00, 0, 0, "R4: still no done");

    // Random stimulus, checked every cycle against the reference model.
    for (i = 0; i < 3000; i = i + 1) begin
      @(negedge clk);
      in = $random;
      reset = ({$random} % 97) == 0;
    end
    @(negedge clk);
    reset = 1'b0;
    @(negedge clk);

    if (fails == 0)
      $display("ASSERTIONS PASS: %0d cycle checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d check(s) failed", fails);
    $finish;
  end
endmodule
