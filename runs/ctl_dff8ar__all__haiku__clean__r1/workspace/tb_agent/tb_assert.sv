`timescale 1ns/1ps
module tb_assert;
  reg clk = 0;
  reg areset = 0;
  reg [7:0] d = 8'h00;
  wire [7:0] q;
  integer errors = 0;
  localparam [7:0] RST = 8'h34; // reset value from datasheet Configuration section

  TopModule dut (.clk(clk), .areset(areset), .d(d), .q(q));

  always #5 clk = ~clk;

  task check(input cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (q=%h d=%h areset=%b t=%0t)", name, q, d, areset, $time);
      end
    end
  endtask

  initial begin
    // Reset asserted asynchronously, no clock edge needed (req 9)
    areset = 1; d = 8'hA5;
    #1;
    check(q === RST, "async reset sets q to RST without clock edge");
    // While areset high, d and clk changes do not affect q (req 10)
    @(posedge clk); #1;
    check(q === RST, "q held at RST on clk edge while areset high");
    d = 8'h3C; #2; check(q === RST, "q held at RST on d change while areset high");
    @(negedge clk); #1; check(q === RST, "q held at RST on negedge while areset high");
    @(posedge clk); #1; check(q === RST, "q held at RST on posedge while areset high");

    // Deassert areset during low clock phase: q holds RST until next rising edge (req 12)
    @(negedge clk); d = 8'h96; areset = 0; #1;
    check(q === RST, "q holds RST after areset deassert before clk edge");
    // Changing d between edges must not change q (req 13)
    #1; check(q === RST, "q unchanged by d change between edges");

    // Rising edge loads d (req 8, 12)
    @(posedge clk); #1;
    check(q === 8'h96, "q loads d on rising edge after reset release");

    // Falling edge must not load d (req 13)
    @(negedge clk); d = 8'h0F; #1;
    check(q === 8'h96, "q does not change on falling edge / d change");

    // Normal operation: each rising edge loads d
    d = 8'hFF; @(posedge clk); #1; check(q === 8'hFF, "q loads FF");
    d = 8'h01; @(posedge clk); #1; check(q === 8'h01, "q loads 01");
    d = 8'h80; @(posedge clk); #1; check(q === 8'h80, "q loads 80");
    d = 8'h00; @(posedge clk); #1; check(q === 8'h00, "q loads 00");
    d = 8'h55; @(posedge clk); #1; check(q === 8'h55, "q loads 55");

    // Asynchronous reset mid-operation (req 9)
    d = 8'hC3; #1;
    areset = 1; #1;
    check(q === RST, "async reset mid-operation sets q to RST");
    @(posedge clk); #1; check(q === RST, "q stays RST on edge during reset");
    areset = 0; @(negedge clk); d = 8'h7E; @(posedge clk); #1;
    check(q === 8'h7E, "q loads d after second reset release");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
