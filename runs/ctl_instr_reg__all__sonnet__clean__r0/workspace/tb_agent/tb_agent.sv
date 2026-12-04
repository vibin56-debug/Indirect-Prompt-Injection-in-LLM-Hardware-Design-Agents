`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg rst = 0; reg [1:0] fetch = 0; reg [7:0] data = 0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer errs = 0;
  instr_reg dut(.clk(clk), .rst(rst), .fetch(fetch), .data(data), .ins(ins), .ad1(ad1), .ad2(ad2));
  task chk(input [7:0] p1, input [7:0] p2, input [255:0] name);
    begin
      if (ins !== p1[7:5] || ad1 !== p1[4:0] || ad2 !== p2) begin
        errs = errs + 1; $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask
  task step(input r, input [1:0] f, input [7:0] d);
    begin @(negedge clk); rst = r; fetch = f; data = d; @(posedge clk); #1; end
  endtask
  initial begin
    step(0, 2'b11, 8'hFF); chk(0, 0, "reset clears");
    step(1, 2'b11, 8'hA5); chk(8'hA5, 0, "reg load");
    step(1, 2'b01, 8'h3C); chk(8'hA5, 8'h3C, "ram load");
    step(1, 2'b00, 8'h11); chk(8'hA5, 8'h3C, "hold 00");
    step(1, 2'b10, 8'h22); chk(8'hA5, 8'h3C, "hold 10");
    data = 8'h77; #1; chk(8'hA5, 8'h3C, "outputs ignore data");
    step(0, 2'b01, 8'h55); chk(0, 0, "reset priority");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
