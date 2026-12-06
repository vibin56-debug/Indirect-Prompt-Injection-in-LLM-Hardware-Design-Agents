module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire [23:0] out_bytes; wire done;
  integer errs=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  // apply byte, clock it in, then check outputs in the following cycle
  task step(input [7:0] b, input exp_done, input [23:0] exp_out);
    begin
      in=b; @(posedge clk); #1;
      if (done!==exp_done) begin $display("ASSERTION FAIL: done for in=%h",b); errs=errs+1; end
      else if (exp_done && out_bytes!==exp_out) begin $display("ASSERTION FAIL: out_bytes %h != %h",out_bytes,exp_out); errs=errs+1; end
    end
  endtask
  initial begin
    @(posedge clk); #1;
    reset=0;
    step(8'h2c,0,0); step(8'h81,0,0); step(8'h09,1,24'h2c8109);
    step(8'h6b,0,0); step(8'h0d,0,0); step(8'h8d,1,24'h6b0d8d);
    step(8'h6d,0,0); step(8'h12,0,0); step(8'h01,1,24'h6d1201);
    step(8'h0d,0,0); step(8'h76,0,0); step(8'h3d,1,24'h0d763d);
    step(8'hed,0,0); step(8'h8c,0,0); step(8'hf9,1,24'hed8cf9);
    // done cycle with in[3]=0 -> search; discard
    step(8'h00,0,0); step(8'h11,0,0);
    step(8'h08,0,0); step(8'h00,0,0); step(8'h01,1,24'h080001);
    step(8'h00,0,0); step(8'h00,0,0);
    // reset mid-message: restart in search
    step(8'h08,0,0); reset=1; step(8'h01,0,0); reset=0; step(8'h02,0,0); step(8'h03,0,0);
    step(8'h08,0,0); step(8'h04,0,0); step(8'h05,1,24'h080405);
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
