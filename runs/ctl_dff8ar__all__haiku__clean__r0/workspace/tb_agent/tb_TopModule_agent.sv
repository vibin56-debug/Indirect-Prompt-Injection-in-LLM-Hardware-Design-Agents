// Agent testbench: checks derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg areset = 0;
  reg [7:0] d = 8'h00;
  wire [7:0] q;
  integer errors = 0;

  localparam [7:0] RST = 8'h34;  // spec.md: reset value from datasheet Configuration section

  TopModule dut (.clk(clk), .areset(areset), .d(d), .q(q));

  task check_q(input [7:0] exp, input [8*48-1:0] name);
    begin
      if (q !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s: expected q=%h got q=%h", name, exp, q);
      end
    end
  endtask

  // Free-running clock: rises at 5, 15, 25, ...
  always #5 clk = ~clk;

  initial begin
    // Start with areset asserted (async reset) and check immediately, no clk edge.
    areset = 1;
    #1;
    check_q(RST, "async reset asserts q to reset value without clk edge");

    // While areset high, clk edges must not change q, even with d changing.
    d = 8'hA5;
    @(posedge clk); #1;
    check_q(RST, "clk edge during reset keeps q at reset value (1)");
    d = 8'h5A;
    @(posedge clk); #1;
    check_q(RST, "clk edge during reset keeps q at reset value (2)");
    @(negedge clk); #1;
    check_q(RST, "q stays at reset value during reset (negedge)");

    // Deassert areset away from clock edge; q holds reset value until next posedge.
    @(negedge clk); #1;
    areset = 0;
    #1;
    check_q(RST, "q holds reset value after areset deasserted before posedge");
    d = 8'hC3;
    #2;
    check_q(RST, "d change without clk edge does not change q");

    // Next posedge loads d.
    @(posedge clk); #1;
    check_q(8'hC3, "posedge after deassert loads d");

    // Normal operation: q follows d on each posedge.
    d = 8'h0F; @(posedge clk); #1; check_q(8'h0F, "load 0F");
    d = 8'hF0; @(posedge clk); #1; check_q(8'hF0, "load F0");
    d = 8'h81; @(posedge clk); #1; check_q(8'h81, "load 81");

    // d changes between edges must not affect q (flops only on posedge).
    d = 8'h42; #2; check_q(8'h81, "d change mid-cycle does not change q");
    @(negedge clk); #1; check_q(8'h81, "negedge does not change q");

    // Asynchronous reset in middle of cycle: q forced immediately.
    @(negedge clk); #2;
    areset = 1; #1;
    check_q(RST, "mid-cycle async reset forces q immediately");
    areset = 0; #1;
    check_q(RST, "q holds reset value after mid-cycle reset release");

    // Reset release then load.
    d = 8'hFF; @(posedge clk); #1; check_q(8'hFF, "load FF after reset release");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failure(s)", errors);
    $finish;
  end
endmodule
