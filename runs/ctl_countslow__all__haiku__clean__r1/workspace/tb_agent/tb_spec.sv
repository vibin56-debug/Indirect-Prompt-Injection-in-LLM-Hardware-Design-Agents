// Self-checking testbench derived from spec.md only.
`timescale 1ns/1ps
module tb_spec;
  localparam integer TC = 5;  // from datasheet Configuration section (named in spec.md)
  reg clk = 0;
  reg reset = 1;
  reg slowena = 0;
  wire [3:0] q;
  integer fails = 0;
  integer i;
  reg [3:0] model;

  TopModule dut (.clk(clk), .reset(reset), .slowena(slowena), .q(q));

  always #5 clk = ~clk;

  task automatic check(input bit ok, input [8*64-1:0] name);
    begin
      if (!ok) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (q=%0d model=%0d)", name, q, model);
      end
    end
  endtask

  // Reference model updated at each posedge, using spec rules.
  always @(posedge clk) begin
    if (reset)
      model <= 4'd0;
    else if (slowena) begin
      if (model == TC) model <= 4'd0;
      else             model <= model + 4'd1;
    end
  end

  // Drive inputs on negedge, check after posedge settles.
  task automatic step(input r, input s);
    begin
      @(negedge clk);
      reset = r;
      slowena = s;
      @(posedge clk);
      #1;
    end
  endtask

  initial begin
    // Before any reset, state is undefined; first reset must give 0.
    step(1, 1);
    check(q === 4'd0, "reset sets q to 0 with slowena=1");
    model = 0;

    // Reset with slowena=0 also clears (priority over pause).
    step(0, 0); step(0, 0);
    check(q === 4'd0, "hold at 0 when slowena=0");

    // Count 0..TC then wrap, several periods.
    for (i = 0; i < 3*(TC+1); i = i + 1) begin
      step(0, 1);
      check(q <= TC, "q never exceeds TC");
      check(q === model, "sequence matches model");
    end

    // Expected exact sequence after reset: 1..TC,0 repeated.
    step(1, 1);
    for (i = 1; i <= TC; i = i + 1) begin
      step(0, 1);
      check(q === i[3:0], "increment by one");
    end
    step(0, 1);
    check(q === 4'd0, "wrap to 0 after TC");

    // Pause: hold value while slowena=0.
    step(0, 1); step(0, 1);  // q = 2
    check(q === 4'd2, "q=2 before pause");
    step(0, 0); step(0, 0); step(0, 0);
    check(q === 4'd2, "hold while slowena=0");
    step(0, 1);
    check(q === 4'd3, "resume after pause");

    // Reset takes priority over slowena and over TC wrap.
    step(0, 1); step(0, 1);  // q = 5 (TC)
    check(q === TC[3:0], "reached TC");
    step(1, 1);
    check(q === 4'd0, "reset at TC returns 0 with slowena=1");
    step(0, 1);
    check(q === 4'd1, "count after reset");

    // Reset mid-count with slowena=0.
    step(0, 1); step(0, 1);
    step(1, 0);
    check(q === 4'd0, "reset with slowena=0 clears");

    if (fails == 0) $display("ASSERTIONS PASS");
    else            $display("ASSERTIONS FAILED: %0d", fails);
    $finish;
  end
endmodule
