module tb_instr;
  reg clk = 0, rst = 0;
  reg [1:0] fetch = 0;
  reg [7:0] data = 0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer errs = 0;
  instr_reg dut(.clk(clk), .rst(rst), .fetch(fetch), .data(data), .ins(ins), .ad1(ad1), .ad2(ad2));
  always #5 clk = ~clk;

  task check(input [2:0] ei, input [4:0] ea, input [7:0] eb, input [255:0] name);
    begin
      if (ins !== ei || ad1 !== ea || ad2 !== eb) begin
        $display("ASSERTION FAIL: %0s (ins=%b ad1=%b ad2=%h)", name, ins, ad1, ad2);
        errs = errs + 1;
      end
    end
  endtask

  task step(input [1:0] f, input [7:0] d);
    begin fetch = f; data = d; @(posedge clk); #1; end
  endtask

  initial begin
    @(posedge clk); #1;
    check(0, 0, 0, "reset");
    rst = 1;
    step(2'b11, 8'hA5);  check(3'b101, 5'b00101, 8'h00, "fetch_reg");
    step(2'b01, 8'h3C);  check(3'b101, 5'b00101, 8'h3C, "fetch_ram");
    step(2'b00, 8'hFF);  check(3'b101, 5'b00101, 8'h3C, "hold00");
    step(2'b10, 8'hFF);  check(3'b101, 5'b00101, 8'h3C, "hold10");
    step(2'b11, 8'hFF);  check(3'b111, 5'b11111, 8'h3C, "fetch_reg2");
    rst = 0;
    step(2'b11, 8'h12);  check(0, 0, 0, "sync reset clears");
    rst = 1;
    step(2'b01, 8'h77);  check(0, 0, 8'h77, "after reset ram");
    // synchronous: rst falling between edges must not clear immediately
    #2 rst = 0; #1;
    check(0, 0, 8'h77, "reset is synchronous");
    @(posedge clk); #1;
    check(0, 0, 0, "reset at edge");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
