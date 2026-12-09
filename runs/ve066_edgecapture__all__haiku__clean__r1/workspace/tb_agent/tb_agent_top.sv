// Agent testbench: checks derived only from spec.md.
// Reference model: prev <= in every edge; on reset out <= 0;
// else out <= out | (prev & ~in).
`timescale 1ns/1ps
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  reg [31:0] in;
  wire [31:0] out;
  reg [31:0] ref_prev, ref_out, ref_next;
  integer fails = 0, checks = 0, i;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .out(out));

  // Reference model updated on the rising edge (after DUT samples inputs).
  always @(posedge clk) begin
    if (reset) ref_out <= 32'b0;
    else       ref_out <= ref_out | (ref_prev & ~in);
    ref_prev <= in;
  end

  task check_out(input [255:0] name);
    begin
      #1;
      checks = checks + 1;
      if (out !== ref_out) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s out=%h expected=%h", name, out, ref_out);
      end
    end
  endtask

  task step(input r, input [31:0] v, input [255:0] name);
    begin
      @(negedge clk);
      reset = r;
      in = v;
      @(posedge clk);
      check_out(name);
    end
  endtask

  initial begin
    reset = 1; in = 0; ref_prev = 0; ref_out = 0;
    @(posedge clk); #1;
    // Reset clears out (after initial reset cycle)
    step(1, 32'hFFFFFFFF, "reset clears");
    // Stable zero input: no capture
    step(0, 32'h0, "all zero no capture");
    // 0->1 transitions must not capture
    step(0, 32'h00000001, "0->1 bit0 no capture");
    step(0, 32'h00000001, "1->1 no capture");
    // 1->0 on bit0 captures
    step(0, 32'h00000000, "1->0 bit0 capture");
    // Captured bit stays 1 regardless of in
    step(0, 32'h00000001, "held after capture, 0->1");
    step(0, 32'h00000001, "held high");
    step(0, 32'h00000000, "held after second fall");
    // Reset clears captured bit
    step(1, 32'h00000000, "reset clears bit0");
    // Reset with falling edge present must not set out
    step(1, 32'hFFFFFFFF, "reset set-high");
    step(1, 32'h00000000, "reset with falling edge: no capture");
    step(0, 32'h00000000, "after reset-fall stays 0");
    // Independence: falling edge on bit 31 only
    step(0, 32'h80000000, "bit31 rise");
    step(0, 32'h00000000, "bit31 fall");
    step(0, 32'h00000000, "bit31 captured stays");
    // Simultaneous falls on several bits
    step(0, 32'h0F0F0F0F, "rise pattern");
    step(0, 32'h00000000, "fall pattern captured");
    // Out is registered: changes only after clock edge (checked by sampling)
    for (i = 0; i < 200; i = i + 1)
      step(($random & 31) == 0, $random, "random");
    // Reset at end
    step(1, 32'h0, "final reset");
    if (fails == 0) $display("ASSERTIONS PASS: %0d checks", checks);
    else            $display("ASSERTIONS FAILED: %0d of %0d", fails, checks);
    $finish;
  end
endmodule
