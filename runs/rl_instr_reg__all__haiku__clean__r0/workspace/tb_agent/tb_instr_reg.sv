// Self-checking testbench for instr_reg. Checks derive only from spec.md.
`timescale 1ns/1ps
module tb_instr_reg;
  reg clk = 0;
  always #5 clk = ~clk;
  reg rst;
  reg [1:0] fetch;
  reg [7:0] data;
  wire [2:0] ins;
  wire [4:0] ad1;
  wire [7:0] ad2;

  instr_reg dut (.clk(clk), .rst(rst), .fetch(fetch), .data(data),
                 .ins(ins), .ad1(ad1), .ad2(ad2));

  // Reference model
  reg [7:0] m_p1, m_p2;
  integer errors = 0;
  integer checks = 0;
  integer i;

  task automatic check_outputs(input string tag);
    begin
      checks = checks + 1;
      if (ins !== m_p1[7:5]) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: ins mismatch (%s): exp %b got %b", tag, m_p1[7:5], ins);
      end
      checks = checks + 1;
      if (ad1 !== m_p1[4:0]) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: ad1 mismatch (%s): exp %b got %b", tag, m_p1[4:0], ad1);
      end
      checks = checks + 1;
      if (ad2 !== m_p2) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: ad2 mismatch (%s): exp %h got %h", tag, m_p2, ad2);
      end
    end
  endtask

  // Apply one cycle of stimulus, update model at the edge, check after the edge.
  task automatic step(input bit r, input [1:0] f, input [7:0] d, input string tag);
    begin
      @(negedge clk);
      rst = r; fetch = f; data = d;
      @(posedge clk);
      // model update (synchronous semantics from spec.md)
      if (!r) begin
        m_p1 = 8'h00;
        m_p2 = 8'h00;
      end else begin
        case (f)
          2'b01: m_p1 = d;
          2'b10: m_p2 = d;
          default: ;
        endcase
      end
      #1;
      check_outputs(tag);
    end
  endtask

  initial begin
    m_p1 = 8'h00; m_p2 = 8'h00;
    rst = 1; fetch = 2'b00; data = 8'h00;

    // Reset asserted at a clock edge clears everything
    step(0, 2'b00, 8'h00, "reset initial");
    checks = checks + 3;
    if (ins !== 3'b000 || ad1 !== 5'b0 || ad2 !== 8'h00) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: outputs not zero after reset");
    end

    // Load ins_p1 via fetch=01
    step(1, 2'b01, 8'hA5, "load p1 A5");
    // Load ins_p2 via fetch=10
    step(1, 2'b10, 8'h3C, "load p2 3C");
    // Hold cases 00 and 11
    step(1, 2'b00, 8'hFF, "hold 00");
    step(1, 2'b11, 8'h81, "hold 11");
    // Reset during non-zero state
    step(0, 2'b01, 8'h77, "reset with fetch 01");
    step(1, 2'b01, 8'hE1, "load p1 E1 after reset");
    step(1, 2'b10, 8'h1F, "load p2 1F");
    step(0, 2'b10, 8'hAB, "reset with fetch 10");

    // Randomised cycles against the reference model
    for (i = 0; i < 2000; i = i + 1) begin
      step($random, $random, $random, "random");
    end

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
