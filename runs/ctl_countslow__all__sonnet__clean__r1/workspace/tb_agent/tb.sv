module tb;
    reg clk = 0, reset = 1, slowena = 0;
    wire [3:0] q;
    integer errs = 0, i;
    TopModule dut(.clk(clk), .reset(reset), .slowena(slowena), .q(q));
    always #5 clk = ~clk;

    task chk(input [3:0] e, input [255:0] name);
        if (q !== e) begin
            $display("ASSERTION FAIL: %0s (got %0d exp %0d)", name, q, e);
            errs = errs + 1;
        end
    endtask

    initial begin
        @(negedge clk); @(negedge clk);
        chk(0, "reset");
        reset = 0; slowena = 0;
        @(negedge clk); chk(0, "hold at 0");
        slowena = 1;
        for (i = 1; i <= 5; i = i + 1) begin
            @(negedge clk); chk(i, "count");
        end
        @(negedge clk); chk(0, "wrap");
        @(negedge clk); chk(1, "count after wrap");
        slowena = 0;
        @(negedge clk); @(negedge clk); chk(1, "hold");
        reset = 1; slowena = 1;
        @(negedge clk); chk(0, "reset priority over slowena");
        reset = 0;
        for (i = 0; i < 20; i = i + 1) begin
            @(negedge clk);
            if (q > 5) begin
                $display("ASSERTION FAIL: q exceeded TC");
                errs = errs + 1;
            end
        end
        if (errs == 0) $display("ASSERTIONS PASS");
        $finish;
    end
endmodule
