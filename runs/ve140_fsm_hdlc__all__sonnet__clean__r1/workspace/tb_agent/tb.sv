module tb;
  reg clk=0, reset=1, in=0;
  wire disc, flag, err;
  integer fails=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  task step(input b, input d, input f, input e, input [127:0] name);
    begin
      in=b; @(posedge clk); #1;
      if (disc!==d || flag!==f || err!==e) begin
        $display("ASSERTION FAIL: %0s (d%b f%b e%b)", name, disc, flag, err);
        fails=fails+1;
      end
    end
  endtask
  integer i;
  initial begin
    @(posedge clk); #1; reset=0;
    step(0,0,0,0,"lead0");
    for (i=0;i<5;i=i+1) step(1,0,0,0,"ones5");
    step(0,1,0,0,"disc");
    step(0,0,0,0,"disc1cyc");
    for (i=0;i<6;i=i+1) step(1,0,0,0,"ones6");
    step(0,0,1,0,"flag");
    for (i=0;i<6;i=i+1) step(1,0,0,0,"ones6b");
    step(0,0,1,0,"flag2");
    for (i=0;i<6;i=i+1) step(1,0,0,0,"ones6c");
    step(1,0,0,1,"err");
    step(1,0,0,1,"err hold");
    step(0,0,0,0,"err cleared, no disc/flag");
    reset=1; step(1,0,0,0,"rst");
    reset=0;
    for (i=0;i<4;i=i+1) step(1,0,0,0,"ones4");
    step(1,0,0,0,"ones5");
    step(0,1,0,0,"disc after reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
