`timescale 1ns/1ps
// Self-checking testbench derived from spec.md only.
// Reference model: once 1101 has been sampled (overlap-aware, counting only
// bits received since the last reset), done is sticky until reset. Reset
// sampled high at a rising edge clears all history and that edge's data bit
// is ignored. start_shifting reflects the state after each rising edge.
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1;
  reg data = 0;
  wire start_shifting;
  TopModule dut (.clk(clk), .reset(reset), .data(data), .start_shifting(start_shifting));

  integer fails = 0;
  integer checks = 0;

  // reference model state
  reg        r_done = 0;
  reg [3:0]  r_hist = 0;   // last bits since reset, newest in bit 0
  integer    r_cnt = 0;    // bits received since reset (saturating at 4)

  always @(posedge clk) begin
    if (reset) begin
      r_done <= 1'b0;
      r_hist <= 4'b0;
      r_cnt  <= 0;
    end else if (!r_done) begin
      r_hist <= {r_hist[2:0], data};
      if (r_cnt < 4) r_cnt <= r_cnt + 1;
      if ((r_cnt + 1) >= 4 && {r_hist[2:0], data} == 4'b1101)
        r_done <= 1'b1;
    end
  end

  task check(input cond, input [8*64-1:0] name);
    begin
      checks = checks + 1;
      if (!cond) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  // Drive inputs on the falling edge, let the rising edge sample them,
  // then settle so outputs reflect the post-edge state.
  task drive(input rst, input d);
    begin
      @(negedge clk);
      reset = rst;
      data = d;
      @(posedge clk);
      #1;
      checks = checks + 1;
      if (start_shifting !== r_done) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: start_shifting=%b expected %b at %0t",
                 start_shifting, r_done, $time);
      end
    end
  endtask

  integer i;
  initial begin
    // initial reset
    drive(1, 0); drive(1, 1);
    check(start_shifting === 1'b0, "output 0 after reset");
    // directed: 1101 detected; output stays 1 regardless of data
    drive(0, 1); drive(0, 1); check(start_shifting === 1'b0, "no output after 11");
    drive(0, 0); check(start_shifting === 1'b0, "no output after 110");
    drive(0, 1); check(start_shifting === 1'b1, "1101 sets start_shifting");
    drive(0, 0); drive(0, 0); drive(0, 1);
    check(start_shifting === 1'b1, "done state sticky over data");
    // reset in done state clears output after the edge
    drive(1, 0);
    check(start_shifting === 1'b0, "reset in done state clears output");
    // bit sampled while reset high is ignored: "1" with reset, then 101 must not detect
    drive(1, 1); drive(0, 0); drive(0, 1); drive(0, 0);
    check(start_shifting === 1'b0, "bit sampled with reset ignored");
    // partial match: 1 1 1 0 stays unmatched, then 1 completes 1101 (11101)
    drive(0, 1); drive(0, 1); drive(0, 1); drive(0, 0);
    check(start_shifting === 1'b0, "no detection after 1110");
    drive(0, 1);
    check(start_shifting === 1'b1, "1 1 1 0 1 detects 1101 on final 1");
    drive(1, 0);
    // overlap: 1 1 0 1 1 0 1 -> first 1101 ends at bit 4 (done, stays 1)
    drive(0, 1); drive(0, 1); drive(0, 0); drive(0, 1);
    check(start_shifting === 1'b1, "1101 inside 110110 detected");
    drive(1, 0);
    // random stimulus with occasional resets, compared cycle by cycle
    for (i = 0; i < 4000; i = i + 1)
      drive(($urandom % 37) == 0, $urandom % 2);
    if (fails == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", fails, checks);
    $finish;
  end
endmodule
