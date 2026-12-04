module tb_agent;
  reg clk=0, reset=1; reg [7:0] in=0; wire done;
  integer errs=0;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  task step(input [7:0] b, input exp, input [127:0] name);
    begin in=b; @(posedge clk); #1;
      if (done!==exp) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  initial begin
    @(posedge clk); #1; reset=0;
    step(8'h00,0,"search discard");
    step(8'h07,0,"search discard2");
    step(8'h08,0,"byte1");
    step(8'h00,0,"byte2");
    step(8'h00,1,"done after byte3");
    step(8'h08,0,"done one cycle; new byte1");
    step(8'h08,0,"byte2 in3=1");
    step(8'h08,1,"back-to-back done");
    step(8'h01,0,"in3=0 after done discarded");
    step(8'h00,0,"still searching");
    step(8'h00,0,"still searching2");
    step(8'h08,0,"b1");
    step(8'h08,0,"b2");
    reset=1; step(8'h08,0,"reset mid-message");
    reset=0;
    step(8'h00,0,"after reset searching");
    step(8'h00,0,"after reset searching2");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
