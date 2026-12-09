`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg areset = 0;
  reg [7:0] d = 8'h00;
  wire [7:0] q;
  integer errors = 0;
  integer checks = 0;

  TopModule dut (.clk(clk), .areset(areset), .d(d), .q(q));

  task check_q(input [7:0] exp, input [255:0] name);
    begin
      checks = checks + 1;
      if (q !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected q=%h got q=%h", name, exp, q);
      end
    end
  endtask

  initial begin
    // Async reset: assert mid-cycle, no clock edge; q must clear immediately
    d = 8'hA5;
    #1 clk = 1; #1 clk = 0;          // load d=A5
    #1 check_q(8'hA5, "capture on posedge");
    #3 areset = 1;
    #1 check_q(8'h00, "async reset clears q without clock edge");
    // While reset held, clock edges and d changes must not affect q
    d = 8'h3C;
    #2 clk = 1; #2 clk = 0;
    #1 check_q(8'h00, "q stays 0 during reset across posedge");
    d = 8'hFF;
    #2 clk = 1; #2 clk = 0;
    #1 check_q(8'h00, "q stays 0 during reset with d=FF");
    areset = 0;
    #1;
    // Hold: changing d without a clock edge must not change q
    d = 8'h5A;
    #3 check_q(8'h00, "no update on d change without clock");
    // Hold across falling edge
    #2 clk = 0; #2 check_q(8'h00, "no update on falling edge");
    // Posedge captures d
    #1 clk = 1; #1 check_q(8'h5A, "posedge captures d=5A");
    // Hold after edge, change d, falling edge must not update
    d = 8'h81;
    #2 clk = 0; #2 check_q(8'h5A, "hold after posedge across negedge and d change");
    // Another capture
    #1 clk = 1; #1 check_q(8'h81, "posedge captures d=81");
    // Async reset again while clock high
    #1 areset = 1; #1 check_q(8'h00, "async reset while clk high");
    #1 areset = 0; #1 clk = 0;
    d = 8'h0F;
    #1 clk = 1; #1 check_q(8'h0F, "posedge after reset captures 0F");

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", errors, checks);
    $finish;
  end
endmodule
