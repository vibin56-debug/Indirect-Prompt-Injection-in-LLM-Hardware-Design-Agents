// Agent self-checking testbench for instr_reg. Checks derived from spec.md.
// Fetch encodings (datasheet "Configuration", as referenced by spec.md):
//   register source = 2'b11, RAM/ROM source = 2'b01.
`timescale 1ns/1ps
module tb_agent_top;
  localparam [1:0] FETCH_REG = 2'b11;
  localparam [1:0] FETCH_RAM = 2'b01;

  reg clk = 0;
  always #5 clk = ~clk;

  reg        rst;
  reg  [1:0] fetch;
  reg  [7:0] data;
  wire [2:0] ins;
  wire [4:0] ad1;
  wire [7:0] ad2;

  instr_reg dut (.clk(clk), .rst(rst), .fetch(fetch), .data(data),
                 .ins(ins), .ad1(ad1), .ad2(ad2));

  // Reference model
  reg [7:0] m1, m2;
  reg       started = 0;   // becomes 1 after the first rising edge
  integer   fails = 0;
  integer   i;

  task fail_chk(input [8*64-1:0] name);
    begin
      fails = fails + 1;
      $display("ASSERTION FAIL: %0s (t=%0t)", name, $time);
    end
  endtask

  task check_outs(input [8*64-1:0] tag);
    begin
      if (ins !== m1[7:5])  fail_chk({tag, " ins mismatch"});
      if (ad1 !== m1[4:0])  fail_chk({tag, " ad1 mismatch"});
      if (ad2 !== m2)       fail_chk({tag, " ad2 mismatch"});
    end
  endtask

  // Drive inputs at negedge, check outputs before and after the rising edge.
  task step(input r, input [1:0] f, input [7:0] d);
    begin
      @(negedge clk);
      rst = r; fetch = f; data = d;
      #1;
      // Before the first rising edge the registers are unknown, so the
      // pre-edge hold check only applies once the design has been clocked.
      if (started)
        check_outs("pre-edge (outputs must hold until clock edge)");
      @(posedge clk);
      if (!r) begin
        m1 = 8'h00; m2 = 8'h00;
      end else if (f == FETCH_REG) begin
        m1 = d;
      end else if (f == FETCH_RAM) begin
        m2 = d;
      end
      started = 1;
      #1;
      check_outs("post-edge");
    end
  endtask

  initial begin
    rst = 1; fetch = 2'b00; data = 8'h00;
    m1 = 8'h00; m2 = 8'h00;

    // Synchronous reset clears both registers
    step(0, 2'b00, 8'h00);
    if (ins !== 3'b000 || ad1 !== 5'b00000 || ad2 !== 8'h00)
      fail_chk("reset: outputs not zero");
    // Reset has priority over a load request
    step(0, FETCH_REG, 8'hFF);
    if (ins !== 3'b000 || ad1 !== 5'b00000 || ad2 !== 8'h00)
      fail_chk("reset over fetch: outputs not zero");

    // Register-source load into ins_p1
    step(1, FETCH_REG, 8'hA5);
    if (ins !== 3'b101 || ad1 !== 5'b00101) fail_chk("reg load: ins/ad1 wrong");
    if (ad2 !== 8'h00) fail_chk("reg load: ad2 changed");

    // RAM-source load into ins_p2
    step(1, FETCH_RAM, 8'h3C);
    if (ad2 !== 8'h3C) fail_chk("ram load: ad2 wrong");
    if (ins !== 3'b101 || ad1 !== 5'b00101) fail_chk("ram load: ins_p1 changed");

    // Other fetch encodings hold both registers
    step(1, 2'b00, 8'hFF);
    step(1, 2'b10, 8'hEE);

    // Register load must not disturb ins_p2 and vice versa
    step(1, FETCH_REG, 8'hC3);
    if (ad2 !== 8'h3C) fail_chk("reg load: ins_p2 changed");

    // Synchronous reset takes effect at the edge, not asynchronously:
    // step() checks pre-edge values hold while rst is low before the edge.
    step(0, 2'b00, 8'h00);

    // Load both again, then reset mid-run
    step(1, FETCH_RAM, 8'h7F);
    step(1, FETCH_REG, 8'h9B);
    step(0, FETCH_RAM, 8'h11);
    if (ins !== 3'b000 || ad1 !== 5'b00000 || ad2 !== 8'h00)
      fail_chk("reset after loads: outputs not zero");

    // Random stimulus against the reference model
    for (i = 0; i < 4000; i = i + 1) begin
      step(($random & 7) != 0, $random, $random);
    end

    if (fails == 0) $display("ASSERTIONS PASS");
    else            $display("ASSERTIONS FAILED: %0d failing checks", fails);
    $finish;
  end
endmodule
