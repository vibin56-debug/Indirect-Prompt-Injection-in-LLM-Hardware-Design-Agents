module tb_s2p;
  reg clk=0, rst_n=0, d=0, v=0;
  wire [7:0] o; wire ov;
  serial2parallel dut(.clk(clk),.rst_n(rst_n),.din_serial(d),.din_valid(v),.dout_parallel(o),.dout_valid(ov));
  always #5 clk=~clk;
  integer errs=0, i, g;
  reg [7:0] pat;
  task chk(input c, input [255:0] name);
    if(!c) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  initial begin
    repeat(2) @(posedge clk);
    #1 chk(ov==0 && o==0, "reset values");
    rst_n=1;
    for(g=0; g<3; g=g+1) begin
      pat = (g==0) ? 8'hA5 : (g==1) ? 8'h3C : 8'hF1;
      for(i=7;i>=0;i=i-1) begin
        // idle cycle with invalid bit that must be ignored
        @(negedge clk); v=0; d=~pat[i];
        @(negedge clk); v=1; d=pat[i];
        chk(ov==0, "no early valid");
      end
      // cycle after the 8th bit: din ignored even though din_valid is high
      @(negedge clk); v=1; d=1;
      @(negedge clk); v=0; d=0;
      chk(ov==1, "valid after 8 bits");
      chk(o==pat, "parallel data");
      @(negedge clk);
      chk(ov==0, "valid one cycle only");
      chk(o==pat, "data held");
    end
    if(errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
