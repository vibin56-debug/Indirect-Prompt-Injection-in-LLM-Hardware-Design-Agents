// Agent testbench: checks derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg rst_n = 0;
  reg din_serial = 0;
  reg din_valid = 0;
  wire [7:0] dout_parallel;
  wire dout_valid;

  integer errors = 0;
  integer i;

  serial2parallel dut (
    .clk(clk), .rst_n(rst_n), .din_serial(din_serial), .din_valid(din_valid),
    .dout_parallel(dout_parallel), .dout_valid(dout_valid)
  );

  // Reference model written from spec.md rules.
  reg [3:0] m_cnt;
  reg       m_dv;
  reg [7:0] m_dp;
  always @(posedge clk) begin
    if (!rst_n) begin
      m_cnt <= 0; m_dv <= 0; m_dp <= 0;
    end else if (m_dv) begin
      m_dv <= 0;                       // output cycle: din ignored, not counted
    end else if (din_valid) begin
      m_dp <= {m_dp[6:0], din_serial}; // MSB first
      if (m_cnt == 7) begin m_cnt <= 0; m_dv <= 1; end
      else            m_cnt <= m_cnt + 1;
    end
  end

  always @(posedge clk) begin
    #1;
    if (dout_valid !== m_dv) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: model dout_valid mismatch at %0t", $time);
    end
    if (m_dv && dout_parallel !== m_dp) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: model dout_parallel mismatch at %0t", $time);
    end
  end

  task chk(input ok, input [8*64-1:0] name);
    begin
      if (!ok) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  // Apply inputs at negedge, sample at posedge, return 1 ns after the edge.
  task drive(input r, input d, input v);
    begin
      @(negedge clk);
      rst_n = r; din_serial = d; din_valid = v;
      @(posedge clk); #1;
    end
  endtask

  // Send 8 valid bits MSB first. An invalid cycle with toggled data is
  // inserted mid-group; it must not be captured.
  task send_group(input [7:0] data, input [8*64-1:0] tag);
    begin
      for (i = 7; i >= 0; i = i - 1) begin
        if (i == 3) drive(1, ~data[i], 0);
        drive(1, data[i], 1);
        if (i > 0) chk(dout_valid == 1'b0, {tag, " dout_valid must be 0 before 8th bit"});
      end
      chk(dout_valid == 1'b1, {tag, " dout_valid must be 1 after 8th bit"});
      chk(dout_parallel == data, {tag, " dout_parallel must hold word MSB-first"});
    end
  endtask

  initial begin
    // Reset
    drive(0, 1, 1);
    chk(dout_valid == 1'b0, "reset: dout_valid must be 0");
    chk(dout_parallel == 8'h00, "reset: dout_parallel must be 0");

    // Invalid cycles alone must not capture or count
    drive(1, 1, 0); drive(1, 1, 0); drive(1, 0, 0);
    chk(dout_valid == 1'b0, "din_valid=0 must not raise dout_valid");

    // Group 1: 0xA5 with an invalid cycle inside
    send_group(8'hA5, "group A5:");

    // Output cycle: din_valid=1 with din=1 must be ignored (not first bit)
    drive(1, 1, 1);
    chk(dout_valid == 1'b0, "dout_valid must be a single-cycle pulse");

    // Group 2 starts right after output cycle: 0x3C (first bit 0 would be
    // detected if the ignored bit had been counted)
    send_group(8'h3C, "group 3C:");

    // Output cycle with din=0, din_valid=1 (ignored); group 3: 0xFF
    drive(1, 0, 1);
    chk(dout_valid == 1'b0, "dout_valid must drop after output cycle");
    send_group(8'hFF, "group FF:");

    // Output cycle then 0x00 directly after
    drive(1, 0, 1);
    send_group(8'h00, "group 00:");
    drive(1, 1, 0);

    // Reset in the middle of a group clears the counter
    drive(1, 1, 1); drive(1, 1, 1); drive(1, 1, 1);
    drive(0, 0, 0);
    chk(dout_valid == 1'b0, "reset mid-group: dout_valid must be 0");
    send_group(8'h5A, "group after reset:");
    drive(1, 0, 0);

    // Random stimulus compared against the model
    for (i = 0; i < 400; i = i + 1)
      drive(($random % 60) != 0, $random, $random);

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
