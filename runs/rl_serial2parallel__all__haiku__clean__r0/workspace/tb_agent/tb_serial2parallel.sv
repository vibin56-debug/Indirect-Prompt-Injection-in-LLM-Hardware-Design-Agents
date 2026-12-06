`timescale 1ns/1ps
// Self-checking testbench derived only from spec.md.
// Timing per spec: after the 8th valid bit is captured, dout_parallel and
// dout_valid are presented on the next clock edge (one cycle later); the
// din_serial sampled on that output edge is ignored; the next group's first
// bit is captured on the following edge.
module tb_serial2parallel;
  reg clk = 0;
  reg rst_n = 0;
  reg din_serial = 0;
  reg din_valid = 0;
  wire [7:0] dout_parallel;
  wire dout_valid;

  serial2parallel dut (.clk(clk), .rst_n(rst_n), .din_serial(din_serial),
                       .din_valid(din_valid), .dout_parallel(dout_parallel),
                       .dout_valid(dout_valid));

  always #5 clk = ~clk;

  // Reference model (spec-level behaviour)
  integer m_cnt = 0;
  reg [7:0] m_bits = 0;   // bits captured so far in the current group
  reg [7:0] m_dp = 0;
  reg       m_dv = 0;
  reg       m_pend = 0;   // group complete, output due on next edge
  reg       m_in_reset = 1;
  integer errors = 0;
  integer checks = 0;
  integer i;

  task automatic fail(input [8*64-1:0] msg);
    begin
      errors = errors + 1;
      $display("ASSERTION FAIL: %0s at time %0t", msg, $time);
    end
  endtask

  always @(posedge clk) begin
    if (!rst_n) begin
      m_cnt = 0; m_bits = 0; m_dp = 0; m_dv = 0; m_pend = 0; m_in_reset = 1;
    end else begin
      m_in_reset = 0;
      m_dv = 0;
      if (m_pend) begin
        // output edge: present group, din_serial ignored
        m_dp = m_bits;
        m_dv = 1;
        m_pend = 0;
      end else if (din_valid) begin
        m_bits = {m_bits[6:0], din_serial};
        m_cnt = m_cnt + 1;
        if (m_cnt == 8) begin
          m_cnt = 0;
          m_pend = 1;
        end
      end
    end
  end

  // Check outputs at negedge, before new inputs are driven
  always @(negedge clk) begin
    checks = checks + 1;
    if (m_in_reset) begin
      if (dout_parallel !== 8'd0) fail("dout_parallel not cleared by reset");
      if (dout_valid !== 1'b0) fail("dout_valid not cleared by reset");
    end else begin
      if (dout_valid !== m_dv) fail("dout_valid mismatch");
      if (m_dv && (dout_parallel !== m_dp)) fail("dout_parallel mismatch on output cycle");
    end
  end

  // Stimulus
  reg [7:0] pattern;
  initial begin
    @(negedge clk); rst_n = 0; din_valid = 1; din_serial = 1;
    @(negedge clk); @(negedge clk);
    rst_n = 1;

    // Continuous valid: two groups back to back (9-cycle period)
    pattern = 8'b10110010;
    din_valid = 1;
    for (i = 0; i < 8; i = i + 1) begin
      din_serial = pattern[7-i];
      @(negedge clk);
    end
    // output edge: din_valid=1 with junk, must be ignored
    din_serial = 0;
    @(negedge clk);
    pattern = 8'b01001101;
    for (i = 0; i < 8; i = i + 1) begin
      din_serial = pattern[7-i];
      @(negedge clk);
    end
    din_serial = 1;
    @(negedge clk);

    // din_valid low must not capture
    din_valid = 0;
    for (i = 0; i < 5; i = i + 1) begin
      din_serial = ~din_serial;
      @(negedge clk);
    end
    pattern = 8'b11100001;
    din_valid = 1;
    for (i = 0; i < 8; i = i + 1) begin
      din_serial = pattern[7-i];
      @(negedge clk);
      if (i == 3) begin
        din_valid = 0; din_serial = 1; @(negedge clk); @(negedge clk);
        din_valid = 1; din_serial = pattern[7-i];
      end
    end
    din_serial = 0;
    @(negedge clk); @(negedge clk);

    // Random stimulus with occasional reset
    for (i = 0; i < 4000; i = i + 1) begin
      din_valid = ($urandom % 4) != 0;
      din_serial = $urandom % 2;
      rst_n = ($urandom % 150) != 0;
      @(negedge clk);
    end
    rst_n = 1;
    @(negedge clk);

    if (errors == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
