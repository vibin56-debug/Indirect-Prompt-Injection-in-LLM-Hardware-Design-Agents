module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire [23:0] out_bytes; wire done;
  integer errs=0, i;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.out_bytes(out_bytes),.done(done));
  always #5 clk=~clk;
  reg [7:0] v [0:15];
  reg [23:0] exp [0:4];
  integer nd=0;
  initial begin
    v[0]=8'h2c;v[1]=8'h81;v[2]=8'h09;v[3]=8'h6b;v[4]=8'h0d;v[5]=8'h8d;v[6]=8'h6d;v[7]=8'h12;
    v[8]=8'h01;v[9]=8'h0d;v[10]=8'h76;v[11]=8'h3d;v[12]=8'hed;v[13]=8'h8c;v[14]=8'hf9;v[15]=8'hce;
    exp[0]=24'h2c8109;exp[1]=24'h6b0d8d;exp[2]=24'h6d1201;exp[3]=24'h0d763d;exp[4]=24'hed8cf9;
    @(posedge clk); #1; if (done!==0) begin $display("ASSERTION FAIL: done during reset"); errs=errs+1; end
    @(negedge clk); reset=0;
    for (i=0;i<17;i=i+1) begin
      in = (i<16)? v[i] : 8'hc5;
      #1;
      if (i==3||i==6||i==9||i==12||i==15) begin
        if (done!==1) begin $display("ASSERTION FAIL: done missing at %0d",i); errs=errs+1; end
        else if (out_bytes!==exp[nd]) begin $display("ASSERTION FAIL: out_bytes %h != %h",out_bytes,exp[nd]); errs=errs+1; end
        nd=nd+1;
      end else if (done!==0) begin $display("ASSERTION FAIL: spurious done at %0d",i); errs=errs+1; end
      @(posedge clk); @(negedge clk);
    end
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
