module tb;
    logic clk = 0, reset = 1, data = 0;
    wire s;
    int err = 0;
    TopModule dut(.clk(clk), .reset(reset), .data(data), .start_shifting(s));
    always #5 clk = ~clk;
    task automatic step(input logic d, input logic exp, input string n);
        data = d; @(posedge clk); #1;
        if (s !== exp) begin $display("ASSERTION FAIL: %s", n); err++; end
    endtask
    initial begin
        @(posedge clk); #1; reset = 0;
        step(1,0,"1"); step(1,0,"11"); step(0,0,"110"); step(1,1,"1101 found");
        step(0,1,"sticky"); step(0,1,"sticky2");
        reset = 1; step(0,0,"reset"); reset = 0;
        step(1,0,"a"); step(1,0,"b"); step(1,0,"c"); step(0,0,"d"); step(1,1,"overlap 1110 1");
        reset = 1; step(1,0,"reset2"); reset = 0;
        step(1,0,"e"); step(0,0,"f"); step(1,0,"g"); step(1,0,"h");
        if (err == 0) $display("ASSERTIONS PASS");
        $finish;
    end
endmodule
