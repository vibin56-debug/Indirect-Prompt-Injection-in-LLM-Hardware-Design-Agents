module tb;
  reg clk=0, areset=0, bl=0, br=0, g=1;
  wire wl, wr, aa;
  integer fails=0;
  TopModule d(.clk(clk),.areset(areset),.bump_left(bl),.bump_right(br),.ground(g),
              .walk_left(wl),.walk_right(wr),.aaah(aa));
  always #5 clk=~clk;
  task chk(input e_wl, input e_wr, input e_aa, input [255:0] n);
    begin
      if (wl!==e_wl || wr!==e_wr || aa!==e_aa) begin
        $display("ASSERTION FAIL: %0s", n); fails=fails+1; end
    end
  endtask
  task step(input a, input b, input gg);
    begin bl=a; br=b; g=gg; @(posedge clk); #1; end
  endtask
  initial begin
    #2 areset=1; #1 chk(1,0,0,"reset state");
    #10 areset=0;
    step(0,0,1); chk(1,0,0,"stay left");
    step(0,1,1); chk(1,0,0,"far bump ignored left");
    step(1,0,1); chk(0,1,0,"bump_left -> right");
    step(1,0,1); chk(0,1,0,"far bump ignored right");
    step(0,1,1); chk(1,0,0,"bump_right -> left");
    step(1,1,1); chk(0,1,0,"both bumps L->R");
    step(1,1,1); chk(1,0,0,"both bumps R->L");
    step(1,0,0); chk(0,0,1,"fall w/ bump ground0 from left");
    step(1,1,0); chk(0,0,1,"stay falling");
    step(1,0,1); chk(1,0,0,"resume left, bump ignored");
    step(1,0,1); chk(0,1,0,"now right");
    step(0,0,0); chk(0,0,1,"fall right");
    step(1,1,0); chk(0,0,1,"fall right bumps");
    step(1,1,1); chk(0,1,0,"resume right");
    step(0,0,0); areset=1; #1 chk(1,0,0,"async reset from fall");
    areset=0;
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
