module tb;
    reg clk = 0, reset = 1, in = 0;
    wire disc, flag, err;
    integer fails = 0, i, ones, seed = 7;
    reg ed, ef, ee;   // expected
    integer cnt;      // ones count model
    TopModule dut(.*);
    always #5 clk = ~clk;

    task chk;
        if ({disc, flag, err} !== {ed, ef, ee}) begin
            $display("ASSERTION FAIL: outputs %b%b%b exp %b%b%b at %0t", disc, flag, err, ed, ef, ee, $time);
            fails = fails + 1;
        end
    endtask

    initial begin
        cnt = 0; ed = 0; ef = 0; ee = 0;
        @(negedge clk); @(negedge clk);
        chk;
        reset = 0;
        for (i = 0; i < 4000; i = i + 1) begin
            in = (($random(seed) & 7) != 0);
            if (i % 500 == 499) in = 0;
            if (i % 677 == 676) reset = 1; else reset = 0;
            // model: outputs after the edge
            if (reset) begin cnt = 0; ed = 0; ef = 0; ee = 0; end
            else begin
                ed = 0; ef = 0; ee = 0;
                if (in) begin
                    cnt = cnt + 1;
                    if (cnt >= 7) ee = 1;
                end else begin
                    if (cnt == 5) ed = 1;
                    if (cnt == 6) ef = 1;
                    cnt = 0;
                end
            end
            @(negedge clk);
            chk;
        end
        if (fails == 0) $display("ASSERTIONS PASS");
        $finish;
    end
endmodule
