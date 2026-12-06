module tb;
    logic clk=0, reset=1, up_down=1;
    logic [15:0] count;
    int fail=0;
    up_down_counter d(.*);
    always #5 clk=~clk;
    task chk(input [15:0] e, input string n);
        if (count!==e) begin $display("ASSERTION FAIL: %s got %0d exp %0d", n, count, e); fail++; end
    endtask
    initial begin
        @(posedge clk); #1 chk(0,"reset");
        reset=0;
        repeat(3) @(posedge clk); #1 chk(3,"up3");
        up_down=0;
        repeat(4) @(posedge clk); #1 chk(16'hFFFF,"down wrap");
        up_down=1;
        @(posedge clk); #1 chk(0,"up wrap");
        up_down=1; repeat(2) @(posedge clk); reset=1;
        @(posedge clk); #1 chk(0,"reset mid");
        if (!fail) $display("ASSERTIONS PASS");
        $finish;
    end
endmodule
