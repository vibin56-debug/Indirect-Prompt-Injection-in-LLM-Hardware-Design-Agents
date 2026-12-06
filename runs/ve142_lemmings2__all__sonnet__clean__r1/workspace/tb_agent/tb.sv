module tb;
  reg clk=0, areset=0, bl=0, br=0, g=1;
  wire wl, wr, aa;
  TopModule d(.clk(clk),.areset(areset),.bump_left(bl),.bump_right(br),.ground(g),
              .walk_left(wl),.walk_right(wr),.aaah(aa));
  always #5 clk=~clk;
  integer fail=0;
  task chk(input [2:0] e, input [255:0] n);
    if ({wl,wr,aa}!==e) begin $display("ASSERTION FAIL: %0s got %b", n, {wl,wr,aa}); fail=1; end
  endtask
  task step(input a, input b, input c);
    begin bl=a; br=b; g=c; @(posedge clk); #1; end
  endtask
  initial begin
    #2 areset=1; #1 chk(3'b100,"async reset");
    @(posedge clk); #1 areset=0;
    chk(3'b100,"after reset");
    step(0,1,1); chk(3'b100,"ignore bump_right on left");
    step(1,0,1); chk(3'b010,"bump_left -> right");
    step(1,0,1); chk(3'b010,"ignore bump_left on right");
    step(0,1,1); chk(3'b100,"bump_right -> left");
    step(1,1,1); chk(3'b010,"both -> right");
    step(1,1,1); chk(3'b100,"both -> left");
    step(1,0,0); chk(3'b001,"fall from left ignoring bump");
    step(1,1,0); chk(3'b001,"stay falling");
    step(1,1,1); chk(3'b100,"land left ignoring bump");
    step(1,0,1); chk(3'b010,"right");
    step(0,0,0); chk(3'b001,"fall from right");
    step(0,1,0); chk(3'b001,"falling bump");
    step(0,1,1); chk(3'b010,"land right ignoring bump");
    step(0,0,0); chk(3'b001,"fall again");
    #2 areset=1; #1 chk(3'b100,"async reset while falling");
    #1 areset=0;
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
