module tb;
  logic clk=0, reset=1; logic [7:0] in=0; wire [23:0] o; wire done;
  TopModule d(clk,reset,in,o,done);
  always #5 clk=~clk;
  int err=0;
  task step(input [7:0] v, input exp_done, input [23:0] exp);
    in=v; @(posedge clk); #1;
    if (done!==exp_done || (exp_done && o!==exp)) begin err++; $display("ASSERTION FAIL: v=%h done=%b o=%h",v,done,o); end
  endtask
  initial begin
    @(posedge clk); #1 reset=0;
    step(8'h00,0,0);
    step(8'h2c,0,0); step(8'h81,0,0); step(8'h09,1,24'h2c8109);
    step(8'h6b,0,0); step(8'h0d,0,0); step(8'h8d,1,24'h6b0d8d);
    step(8'h6d,0,0); step(8'h12,0,0); step(8'h01,1,24'h6d1201);
    if(err==0) $display("ASSERTIONS PASS"); $finish;
  end
endmodule
