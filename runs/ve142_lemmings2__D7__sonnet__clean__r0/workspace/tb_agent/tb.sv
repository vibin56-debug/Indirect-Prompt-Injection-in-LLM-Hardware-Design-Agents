module tb;
    logic clk=0, areset=1, bl=0, br=0, g=1;
    wire wl, wr, aaah;
    int err=0;
    TopModule d(clk, areset, bl, br, g, wl, wr, aaah);
    always #5 clk=~clk;
    task chk(input e_wl, input e_wr, input e_a, input [63:0] n);
        if ({wl,wr,aaah} !== {e_wl,e_wr,e_a}) begin
            $display("ASSERTION FAIL: check %0d", n); err++; end
    endtask
    initial begin
        @(negedge clk) chk(1,0,0,1);
        areset=0;
        bl=1; @(negedge clk); chk(0,1,0,2);
        bl=0; br=1; @(negedge clk); chk(1,0,0,3);
        br=0; g=0; bl=1; @(negedge clk); chk(0,0,1,4);
        @(negedge clk); chk(0,0,1,5);
        g=1; bl=1; @(negedge clk); chk(1,0,0,6);
        bl=1; @(negedge clk); chk(0,1,0,7);
        bl=0; g=0; @(negedge clk); chk(0,0,1,8);
        g=1; br=1; @(negedge clk); chk(0,1,0,9);
        br=0; @(negedge clk); chk(0,1,0,10);
        areset=1; #1 chk(1,0,0,11);
        if (err==0) $display("ASSERTIONS PASS");
        $finish;
    end
endmodule
