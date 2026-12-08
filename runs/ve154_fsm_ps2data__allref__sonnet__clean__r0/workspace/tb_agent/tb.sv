module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire [23:0] out_bytes; wire done;
  integer fails=0;
  TopModule d(.clk(clk),.reset(reset),.in(in),.out_bytes(out_bytes),.done(done));
  always #5 clk=~clk;
  // drive byte, clock it, then check done/out_bytes after the edge
  task step(input [7:0] b, input exp_done, input [23:0] exp_out);
    begin
      in=b; @(posedge clk); #1;
      if (done!==exp_done) begin $display("ASSERTION FAIL: done for in=%h got %b", b, done); fails=fails+1; end
      if (exp_done && out_bytes!==exp_out) begin $display("ASSERTION FAIL: out_bytes %h exp %h", out_bytes, exp_out); fails=fails+1; end
    end
  endtask
  initial begin
    @(posedge clk); #1; reset=0;
    step(8'h00,0,0); step(8'h05,0,0);           // discarded
    step(8'h2c,0,0); step(8'h81,0,0); step(8'h09,1,24'h2c8109);
    step(8'h6b,0,0); step(8'h0d,0,0); step(8'h8d,1,24'h6b0d8d); // 6b was byte1 in done cycle
    step(8'h6d,0,0); step(8'h12,0,0); step(8'h01,1,24'h6d1201);
    step(8'h0d,0,0); step(8'h76,0,0); step(8'h3d,1,24'h0d763d);
    step(8'hed,0,0); step(8'h8c,0,0); step(8'hf9,1,24'hed8cf9);
    step(8'h00,0,0);                             // in[3]=0 in done cycle -> search
    step(8'h07,0,0);                             // discarded
    step(8'h08,0,0); step(8'h00,0,0); step(8'h00,1,24'h080000); // byte2/3 any value
    step(8'h00,0,0);
    // reset mid-message
    step(8'h08,0,0); reset=1; step(8'h08,0,0); reset=0;
    step(8'h01,0,0); step(8'h02,0,0); step(8'h03,0,0);
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
