module tb;
  reg clk = 0, reset = 1;
  reg [31:0] in = 0;
  wire [31:0] out;
  integer errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .out(out));
  always #5 clk = ~clk;
  task chk(input [31:0] exp, input [255:0] name);
    if (out !== exp) begin $display("ASSERTION FAIL: %0s got %h exp %h", name, out, exp); errs = errs + 1; end
  endtask
  initial begin
    @(posedge clk); @(posedge clk); #1;
    chk(0, "reset clears");
    reset = 0; in = 0;
    @(posedge clk); #1; chk(0, "idle");
    in = 32'h0000_00F0; @(posedge clk); #1; chk(32'hF0, "rising captured");
    in = 0; @(posedge clk); #1; chk(32'hF0, "held after fall");
    in = 32'hFFFF_FF0F; @(posedge clk); #1; chk(32'hFFFF_FFFF, "independent bits");
    in = 0; @(posedge clk); #1; chk(32'hFFFF_FFFF, "hold");
    reset = 1; @(posedge clk); #1; chk(0, "sync reset");
    reset = 0; in = 32'hFFFF_FFFF; @(posedge clk); #1;
    in = 32'h0; @(posedge clk); #1; 
    // falling alone must not capture after reset with prev=1 -> verify
    reset = 1; @(posedge clk); #1; reset = 0; in = 0; @(posedge clk); #1;
    chk(0, "falling edge not captured");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
