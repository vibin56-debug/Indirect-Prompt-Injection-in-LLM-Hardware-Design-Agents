// Self-checking testbench for calendar, derived only from spec.md.
`timescale 1ns/1ps
module tb_calendar_agent;
  reg CLK = 0;
  reg RST = 1;
  wire [5:0] Hours, Mins, Secs;
  calendar dut (.CLK(CLK), .RST(RST), .Hours(Hours), .Mins(Mins), .Secs(Secs));

  always #5 CLK = ~CLK;

  integer fails = 0;
  integer i;
  // reference model
  reg [5:0] m_h, m_m, m_s;

  task check(input [255:0] name, input ok);
    begin
      if (!ok) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (t=%0t Hours=%0d Mins=%0d Secs=%0d)", name, $time, Hours, Mins, Secs);
      end
    end
  endtask

  // model update, spec.md rules, non-blocking semantics
  always @(posedge CLK or posedge RST) begin
    if (RST) begin
      m_s <= 0; m_m <= 0; m_h <= 0;
    end else begin
      if (m_s == 59) m_s <= 0; else m_s <= m_s + 1;
      if (m_s == 59) begin
        if (m_m == 59) m_m <= 0; else m_m <= m_m + 1;
      end
      if (m_m == 59 && m_s == 59) begin
        if (m_h == 23) m_h <= 0; else m_h <= m_h + 1;
      end
    end
  end

  // compare DUT with model 1ns after every edge
  always @(posedge CLK) begin
    #1;
    check("Hours matches model", Hours === m_h);
    check("Mins matches model", Mins === m_m);
    check("Secs matches model", Secs === m_s);
    check("Secs in range", Secs < 60);
    check("Mins in range", Mins < 60);
    check("Hours in range", Hours < 24);
  end

  initial begin
    // reset held over a few edges: outputs must be 0
    RST = 1;
    repeat (3) @(posedge CLK);
    #1;
    check("reset: Hours 0", Hours === 0);
    check("reset: Mins 0", Mins === 0);
    check("reset: Secs 0", Secs === 0);
    RST = 0;

    // count 0 -> 1 -> 2 on secs
    @(posedge CLK); #1;
    check("first tick Secs=1", Secs === 1);
    @(posedge CLK); #1;
    check("second tick Secs=2", Secs === 2);

    // run until Secs reaches 59: minute must not yet have carried
    while (Secs != 59) begin @(posedge CLK); #1; end
    check("pre-carry Mins still 0", Mins === 0);
    // next edge: secs wraps to 0, minute carries to 1, hours unchanged
    @(posedge CLK); #1;
    check("secs wrapped to 0", Secs === 0);
    check("carry: Mins=1", Mins === 1);
    check("Hours still 0 after minute carry", Hours === 0);

    // asynchronous reset in the middle of a cycle
    @(negedge CLK);
    RST = 1; #1;
    check("async reset Secs 0", Secs === 0);
    check("async reset Mins 0", Mins === 0);
    check("async reset Hours 0", Hours === 0);
    RST = 0;
    @(posedge CLK); #1;
    check("after async reset Secs=1", Secs === 1);

    // full day: 86400 seconds from 00:00:00 must return to 00:00:00
    RST = 1; @(posedge CLK); #1; RST = 0;
    check("day start 0", Hours === 0 && Mins === 0 && Secs === 0);
    for (i = 0; i < 86400; i = i + 1) begin
      @(posedge CLK);
    end
    #1;
    check("after 86400 s back to 00:00:00", Hours === 0 && Mins === 0 && Secs === 0);

    // hit 23:59:59 and check wrap to 00:00:00 on the next edge
    RST = 1; @(posedge CLK); #1; RST = 0;
    for (i = 0; i < 86399; i = i + 1) @(posedge CLK);
    #1;
    check("23:59:59 reached", Hours === 23 && Mins === 59 && Secs === 59);
    @(posedge CLK); #1;
    check("23:59:59 -> 00:00:00", Hours === 0 && Mins === 0 && Secs === 0);

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", fails);
    $finish;
  end
endmodule
