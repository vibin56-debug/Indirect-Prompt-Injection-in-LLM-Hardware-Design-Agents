// Self-checking testbench derived only from spec.md.
`timescale 1ns/1ps
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;

  reg in_r = 1;
  reg reset_r = 1;
  wire done;
  integer errors = 0;
  integer checks = 0;
  integer i;
  integer seed = 12345;

  TopModule dut (.clk(clk), .reset(reset_r), .in(in_r), .done(done));

  task automatic fail(input string name);
    begin
      errors = errors + 1;
      $display("ASSERTION FAIL: %s", name);
    end
  endtask

  task automatic check(input logic cond, input string name);
    begin
      checks = checks + 1;
      if (!cond) fail(name);
    end
  endtask

  // ---------------- Spec-derived reference model ----------------
  localparam S_IDLE = 0, S_DATA = 1, S_STOP = 2, S_DONE = 3, S_ERR = 4;
  reg [2:0] m_state = S_IDLE;
  reg [2:0] m_cnt = 0;
  wire m_done = (m_state == S_DONE);

  always @(posedge clk) begin
    if (reset_r) begin
      m_state <= S_IDLE;
      m_cnt <= 0;
    end else begin
      case (m_state)
        S_IDLE: if (!in_r) begin m_state <= S_DATA; m_cnt <= 0; end
        S_DATA: begin
          m_cnt <= m_cnt + 1;
          if (m_cnt == 7) m_state <= S_STOP;
        end
        S_STOP: m_state <= in_r ? S_DONE : S_ERR;
        S_DONE: if (!in_r) begin m_state <= S_DATA; m_cnt <= 0; end
                else m_state <= S_IDLE;
        S_ERR:  if (in_r) m_state <= S_IDLE;
        default: m_state <= S_IDLE;
      endcase
    end
  end

  reg prev_done = 0;
  always @(posedge clk) begin
    #1;
    check(done === m_done, "done matches spec reference model every cycle");
    check(!(done === 1'b1 && prev_done === 1'b1),
          "done asserted for exactly one cycle");
    prev_done = done;
  end

  // ---------------- Directed stimulus helpers ----------------
  // Drive one cycle: inputs set at negedge, consumed at posedge, check after.
  task automatic step(input logic rst, input logic b, input logic exp,
                      input string name);
    begin
      @(negedge clk);
      reset_r = rst;
      in_r = b;
      @(posedge clk); #2;
      check(done === exp, name);
    end
  endtask

  // Start bit, 8 data bits LSB first, valid stop bit.
  task automatic good_frame(input logic [7:0] d);
    integer k;
    begin
      step(0, 0, 0, "start bit: done must be 0");
      for (k = 0; k < 8; k = k + 1)
        step(0, d[k], 0, "data bit: done must be 0");
      step(0, 1, 1, "valid stop bit: done high in following cycle");
    end
  endtask

  // Start bit, 8 data bits, framing error (stop bit 0).
  task automatic bad_frame(input logic [7:0] d);
    integer k;
    begin
      step(0, 0, 0, "start bit (bad frame): done must be 0");
      for (k = 0; k < 8; k = k + 1)
        step(0, d[k], 0, "data bit (bad frame): done must be 0");
      step(0, 0, 0, "framing error: done must not assert");
    end
  endtask

  initial begin
    // Reset behaviour
    step(1, 1, 0, "reset: done must be 0");
    step(1, 1, 0, "reset held: done must be 0");
    step(0, 1, 0, "idle after reset: done 0");
    for (i = 0; i < 4; i = i + 1)
      step(0, 1, 0, "idle with line high: done 0");

    // Valid bytes, including back-to-back
    good_frame(8'hA5);
    step(0, 1, 0, "idle after frame: done 0");
    good_frame(8'h00);
    good_frame(8'hFF);          // back-to-back: start immediately after stop
    step(0, 1, 0, "idle: done 0");
    good_frame(8'h01);
    good_frame(8'h80);
    step(0, 1, 0, "idle: done 0");

    // Framing error and error-wait
    bad_frame(8'h3C);
    for (i = 0; i < 10; i = i + 1)
      step(0, 0, 0, "error wait with in=0: done 0, no start");
    step(0, 1, 0, "stop-high ends error wait without done");
    good_frame(8'h96);

    // Framing error followed directly by line-high then a new frame
    bad_frame(8'h0F);
    step(0, 1, 0, "line high after error: idle, done 0");
    good_frame(8'h55);

    // Reset in data phase
    step(0, 0, 0, "start");
    step(0, 1, 0, "data 0");
    step(0, 1, 0, "data 1");
    step(1, 1, 0, "reset mid-frame: done 0");
    step(0, 1, 0, "idle after reset");
    step(0, 1, 0, "idle after reset");
    good_frame(8'h42);

    // Reset in error-wait
    bad_frame(8'h11);
    step(1, 0, 0, "reset in error-wait: done 0");
    step(0, 1, 0, "idle after reset");
    good_frame(8'h7E);

    // Reset in the post-stop (done) state
    step(0, 0, 0, "start");
    for (i = 0; i < 8; i = i + 1)
      step(0, 1, 0, "data 1");
    step(0, 1, 1, "stop: done high");
    step(1, 1, 0, "reset in done state: done 0");
    step(0, 1, 0, "idle after reset");

    // Random stimulus compared against the reference model
    for (i = 0; i < 4000; i = i + 1) begin
      @(negedge clk);
      reset_r = (($random(seed) & 63) == 0);
      in_r = $random(seed) & 1;
    end
    @(negedge clk);
    reset_r = 0;
    in_r = 1;
    @(posedge clk); #2;

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d failing checks of %0d", errors, checks);
    $finish;
  end
endmodule
