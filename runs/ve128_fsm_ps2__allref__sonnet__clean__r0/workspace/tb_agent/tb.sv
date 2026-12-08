module tb_agent;
  reg clk=0, reset=1; reg [7:0] in=0; wire done;
  integer errs=0;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  task step(input [7:0] b, input exp, input [255:0] name);
    begin in=b; @(negedge clk); 
      if (done!==exp) begin $display("ASSERTION FAIL: %0s",name); errs=errs+1; end
    end
  endtask
  initial begin
    @(negedge clk); @(negedge clk); reset=0;
    // done is checked after the edge that samples the byte
    step(8'h00,0,"discard0");
    step(8'h08,0,"byte1");
    step(8'h00,0,"byte2");
    step(8'h00,1,"done after byte3");
    step(8'h00,0,"done one cycle (in[3]=0 -> search)");
    step(8'h08,0,"byte1 again");
    step(8'h08,0,"byte2");
    step(8'h08,1,"done 2");
    step(8'h08,0,"back-to-back byte1 from done");
    step(8'h00,0,"byte2 b2b");
    step(8'h00,1,"done b2b");
    step(8'h00,0,"idle");
    step(8'h00,0,"idle2");
    step(8'h08,0,"b1"); reset=1; step(8'h08,0,"reset mid"); reset=0;
    step(8'h00,0,"searching after reset");
    step(8'h00,0,"still searching");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
