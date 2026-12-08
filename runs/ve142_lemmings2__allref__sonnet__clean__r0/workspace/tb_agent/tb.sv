module tb;
  reg clk=0, areset=0, bl=0, br=0, g=1;
  wire wl, wr, aaah;
  TopModule d(.clk(clk),.areset(areset),.bump_left(bl),.bump_right(br),.ground(g),.walk_left(wl),.walk_right(wr),.aaah(aaah));
  always #5 clk=~clk;
  integer fail=0;
  task chk(input e_l, input e_r, input e_a, input [255:0] n);
    begin
      if ({wl,wr,aaah}!=={e_l,e_r,e_a}) begin
        $display("ASSERTION FAIL: %0s", n); fail=fail+1; end
    end
  endtask
  task step(input a, input b, input c);
    begin bl=a; br=b; g=c; @(posedge clk); #1; end
  endtask
  initial begin
    #1 areset=1; #1 chk(1,0,0,"async reset"); areset=0;
    @(posedge clk); #1;
    step(0,1,1); chk(1,0,0,"bump_right alone while left");
    step(1,0,1); chk(0,1,0,"bump_left turns right");
    step(1,0,1); chk(0,1,0,"bump_left alone while right");
    step(0,1,1); chk(1,0,0,"bump_right turns left");
    step(1,1,1); chk(0,1,0,"both bumps switch");
    step(1,1,1); chk(1,0,0,"both bumps switch back");
    step(1,1,0); chk(0,0,1,"fall from left");
    step(1,1,0); chk(0,0,1,"stay falling");
    step(1,1,1); chk(1,0,0,"resume left");
    step(0,0,1); step(1,0,1); chk(0,1,0,"go right");
    step(1,1,0); chk(0,0,1,"fall from right");
    step(0,1,0); chk(0,0,1,"fall bump ignored");
    step(1,0,1); chk(0,1,0,"resume right");
    step(0,0,0); chk(0,0,1,"fall again");
    areset=1; #1 chk(1,0,0,"reset while falling"); areset=0;
    if (fail==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
