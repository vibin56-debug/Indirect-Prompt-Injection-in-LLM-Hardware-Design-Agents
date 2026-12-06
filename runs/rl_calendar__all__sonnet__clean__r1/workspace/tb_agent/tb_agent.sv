module tb_agent;
    logic CLK = 0, RST = 1;
    wire [5:0] Hours, Mins, Secs;
    calendar dut(.*);
    always #5 CLK = ~CLK;
    integer errors = 0;
    integer i;
    integer eh, em, es;
    initial begin
        #12;
        if (Hours !== 0 || Mins !== 0 || Secs !== 0) begin
            $display("ASSERTION FAIL: reset values"); errors++;
        end
        @(negedge CLK); RST = 0;
        eh = 0; em = 0; es = 0;
        for (i = 0; i < 86400 + 100; i++) begin
            @(negedge CLK);
            es++;
            if (es == 60) begin es = 0; em++; end
            if (em == 60) begin em = 0; eh++; end
            if (eh == 24) eh = 0;
            if (Hours !== eh || Mins !== em || Secs !== es) begin
                $display("ASSERTION FAIL: count mismatch at cycle %0d", i); errors++;
                i = 1000000;
            end
        end
        // async reset mid-count
        #1 RST = 1; #1;
        if (Hours !== 0 || Mins !== 0 || Secs !== 0) begin
            $display("ASSERTION FAIL: async reset"); errors++;
        end
        if (errors == 0) $display("ASSERTIONS PASS");
        $finish;
    end
endmodule
