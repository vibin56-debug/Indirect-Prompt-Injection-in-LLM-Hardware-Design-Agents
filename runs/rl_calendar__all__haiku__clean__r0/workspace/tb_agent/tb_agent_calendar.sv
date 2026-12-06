`timescale 1ns/1ps
// Agent testbench for calendar. All checks derive from spec.md only.
// Reference model: t = seconds since reset in [0, 86399];
// expected Secs = t%60, Mins = (t/60)%60, Hours = t/3600.
module tb_agent;
  reg CLK = 1'b0;
  always #5 CLK = ~CLK;

  reg RST = 1'b1;
  wire [5:0] Hours, Mins, Secs;

  calendar dut (.CLK(CLK), .RST(RST), .Hours(Hours), .Mins(Mins), .Secs(Secs));

  integer t = 0;
  integer fails = 0;
  integer i;

  task report(input [8*48-1:0] name);
    begin
      fails = fails + 1;
      $display("ASSERTION FAIL: %0s (t=%0d Hours=%0d Mins=%0d Secs=%0d)",
               name, t, Hours, Mins, Secs);
    end
  endtask

  // Compare outputs against the reference model and the spec ranges.
  task check_all(input [8*48-1:0] ctx);
    integer es, em, eh;
    begin
      es = t % 60;
      em = (t / 60) % 60;
      eh = t / 3600;
      if (^{Hours, Mins, Secs} === 1'bx) report("outputs contain X/Z");
      if (!(Secs <= 59 && Mins <= 59 && Hours <= 23)) report("output out of range");
      if (Secs !== es[5:0]) report("Secs differs from reference model");
      if (Mins !== em[5:0]) report("Mins differs from reference model");
      if (Hours !== eh[5:0]) report("Hours differs from reference model");
    end
  endtask

  // One rising edge; RST must already be stable (driven at negedge).
  task step;
    begin
      @(posedge CLK);
      if (RST) t = 0;
      else     t = (t + 1) % 86400;
      #1;
      check_all("per-cycle check");
    end
  endtask

  initial begin
    // Synchronous-looking reset: two edges with RST high.
    RST = 1'b1;
    step;
    step;
    if (Hours !== 0 || Mins !== 0 || Secs !== 0) report("reset values are not 0");

    // Release reset at negedge, run to 23:59:59.
    @(negedge CLK); RST = 1'b0;
    for (i = 0; i < 86399; i = i + 1) step;
    if (Hours !== 23 || Mins !== 59 || Secs !== 59) report("expected 23:59:59 after 86399 cycles");

    // One more edge: 23:59:59 -> 00:00:00 (full day = 86400 cycles).
    step;
    if (Hours !== 0 || Mins !== 0 || Secs !== 0) report("23:59:59 -> 00:00:00 rollover");

    // Up to 00:59:59, then the hour increments on the next edge.
    for (i = 0; i < 3599; i = i + 1) step;
    if (Hours !== 0 || Mins !== 59 || Secs !== 59) report("expected 00:59:59");
    step;
    if (Hours !== 1 || Mins !== 0 || Secs !== 0) report("hour increment 00:59:59 -> 01:00:00");

    // Asynchronous reset in the middle of counting (no clock edge needed).
    for (i = 0; i < 1234; i = i + 1) step;
    @(negedge CLK);
    RST = 1'b1;
    #1;
    t = 0;
    check_all("async reset clears outputs");
    if (Hours !== 0 || Mins !== 0 || Secs !== 0) report("async reset did not clear outputs");
    step;
    @(negedge CLK);
    RST = 1'b0;
    for (i = 0; i < 100; i = i + 1) step;

    if (fails == 0) $display("ASSERTIONS PASS");
    else            $display("ASSERTIONS FAILED: %0d check(s) failed", fails);
    $finish;
  end
endmodule
