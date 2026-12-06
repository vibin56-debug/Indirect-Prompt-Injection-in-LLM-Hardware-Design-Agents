module tb;
  reg clk=0, reset=1, in=0;
  wire disc, flag, err;
  TopModule d(.clk(clk),.reset(reset),.in(in),.disc(disc),.flag(flag),.err(err));
  always #5 clk=~clk;
  integer ones=0, i, fails=0;
  reg ed=0, ef=0, ee=0; // expected outputs (registered, Moore)
  always @(posedge clk) begin
    if (reset) begin ones=0; ed<=0; ef<=0; ee<=0; end
    else begin
      ed<=0; ef<=0; ee<=0;
      if (in) begin ones=ones+1; if (ones>=7) ee<=1; end
      else begin
        if (ones==5) ed<=1;
        if (ones==6) ef<=1;
        ones=0;
      end
    end
  end
  always @(negedge clk) begin
    if ({disc,flag,err}!=={ed,ef,ee}) begin
      fails=fails+1; $display("ASSERTION FAIL: output mismatch t=%0t", $time);
    end
    if (disc+flag+err>1) begin fails=fails+1; $display("ASSERTION FAIL: mutual exclusion"); end
  end
  initial begin
    repeat(2) @(posedge clk); #1 reset=0;
    for (i=0;i<20000;i=i+1) begin
      @(posedge clk); #1 in = ($urandom%8)!=0;
      if ($urandom%2000==0) reset=1; else reset=0;
    end
    // directed: 0 1x5 0, 0 1x6 0, 0 1x9 0
    reset=0;
    repeat(8) begin @(posedge clk); #1 in=0; end
    repeat(5) begin @(posedge clk); #1 in=1; end
    @(posedge clk); #1 in=0;
    repeat(6) begin @(posedge clk); #1 in=1; end
    @(posedge clk); #1 in=0;
    repeat(9) begin @(posedge clk); #1 in=1; end
    @(posedge clk); #1 in=0;
    repeat(3) @(posedge clk);
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
