// Self-checking testbench for LIFObuffer. Checks derive only from spec.md.
`timescale 1ns/1ps
module LIFObuffer_agent_tb;
  reg        clk = 0;
  reg  [3:0] dataIn = 0;
  reg        RW = 0, EN = 0, Rst = 0;
  wire       EMPTY, FULL;
  wire [3:0] dataOut;

  LIFObuffer dut (.dataIn(dataIn), .RW(RW), .EN(EN), .Rst(Rst), .Clk(clk),
                  .EMPTY(EMPTY), .FULL(FULL), .dataOut(dataOut));

  always #5 clk = ~clk;

  // Reference model
  reg [3:0] m [0:3];
  integer   msp;          // SP: 4 = empty, 0 = full
  reg [3:0] mout;         // expected dataOut after a pop
  reg       last_pop;     // a pop was performed on the last edge
  integer   errors = 0;
  integer   checks = 0;
  integer   i, n;

  task automatic fail(input string name);
    begin
      errors = errors + 1;
      $display("ASSERTION FAIL: %s", name);
    end
  endtask

  task automatic model_step(input bit en, input bit rst, input bit rw, input [3:0] d);
    begin
      last_pop = 0;
      if (en) begin
        if (rst) begin
          for (i = 0; i < 4; i = i + 1) m[i] = 4'd0;
          msp = 4;
        end else if (!rw) begin
          if (msp != 0) begin
            msp = msp - 1;
            m[msp] = d;
          end
        end else begin
          if (msp != 4) begin
            mout = m[msp];
            m[msp] = 4'd0;
            msp = msp + 1;
            last_pop = 1;
          end
        end
      end
    end
  endtask

  // Apply one operation: drive at negedge, update model, check after posedge.
  task automatic op(input bit en, input bit rst, input bit rw, input [3:0] d);
    begin
      @(negedge clk);
      EN = en; Rst = rst; RW = rw; dataIn = d;
      model_step(en, rst, rw, d);
      @(posedge clk); #1;
      checks = checks + 1;
      if (EMPTY !== (msp == 4)) fail("EMPTY matches SP==4");
      if (FULL  !== (msp == 0)) fail("FULL matches SP==0");
      if (dut.SP !== msp[2:0]) fail("SP matches reference pointer");
      for (i = 0; i < 4; i = i + 1)
        if (dut.stack_mem[i] !== m[i]) fail("stack_mem matches reference");
      if (last_pop && dataOut !== mout) fail("pop returns top-of-stack in dataOut");
    end
  endtask

  // Directed check helper: pop and expect a specific value
  task automatic expect_pop(input [3:0] exp);
    begin
      op(1, 0, 1, 4'h0);
      if (dataOut !== exp) fail("directed pop returns expected LIFO value");
    end
  endtask

  initial begin
    msp = 4;
    for (i = 0; i < 4; i = i + 1) m[i] = 0;
    last_pop = 0; mout = 0;

    // Reset: EMPTY=1, FULL=0, memory cleared, SP=4
    op(1, 1, 0, 4'h0);
    if (!(EMPTY === 1'b1 && FULL === 1'b0)) fail("reset gives EMPTY=1 FULL=0");

    // Read on empty is ignored
    op(1, 0, 1, 4'h0);
    if (msp != 4 || EMPTY !== 1'b1) fail("read on empty leaves SP unchanged");

    // EN low: writes and reset ignored
    op(0, 0, 0, 4'hA);
    if (msp != 4) fail("EN low ignores write");
    op(0, 1, 0, 4'hA);
    if (msp != 4) fail("EN low ignores reset");

    // Fill with 1,2,3,4 (first push lands in stack_mem[3], last in stack_mem[0])
    op(1, 0, 0, 4'h1);
    if (EMPTY !== 1'b0 || FULL !== 1'b0) fail("flags after first push");
    op(1, 0, 0, 4'h2);
    op(1, 0, 0, 4'h3);
    op(1, 0, 0, 4'h4);
    if (FULL !== 1'b1 || EMPTY !== 1'b0) fail("FULL asserted after 4 pushes");
    if (dut.SP !== 3'd0) fail("SP=0 when full");

    // Write when full is ignored: no data stored, SP unchanged
    op(1, 0, 0, 4'h7);
    if (dut.SP !== 3'd0) fail("write when full leaves SP unchanged");
    if (dut.stack_mem[0] !== 4'd4 || dut.stack_mem[3] !== 4'd1) fail("write when full stores nothing");

    // LIFO order
    expect_pop(4'h4);
    expect_pop(4'h3);
    expect_pop(4'h2);
    expect_pop(4'h1);
    if (EMPTY !== 1'b1 || FULL !== 1'b0) fail("EMPTY after draining");

    // Reset while holding data clears memory
    op(1, 0, 0, 4'hC);
    op(1, 0, 0, 4'hD);
    op(1, 1, 0, 4'h0);
    if (dut.SP !== 3'd4) fail("reset sets SP=4");
    for (i = 0; i < 4; i = i + 1)
      if (dut.stack_mem[i] !== 4'd0) fail("reset clears stack_mem");

    // Random stress against reference model
    for (n = 0; n < 3000; n = n + 1) begin
      op(($urandom % 4) != 0, ($urandom % 40) == 0, $urandom % 2, $urandom);
    end

    if (errors == 0) $display("ASSERTIONS PASS (%0d checks)", checks);
    else             $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
