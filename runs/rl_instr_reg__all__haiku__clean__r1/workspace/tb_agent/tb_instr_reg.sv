`timescale 1ns/1ps
// Self-checking testbench derived only from spec.md.
module tb_instr_reg;
  reg clk = 0;
  always #5 clk = ~clk;
  reg rst;
  reg [1:0] fetch;
  reg [7:0] data;
  wire [2:0] ins;
  wire [4:0] ad1;
  wire [7:0] ad2;
  integer errors = 0;
  integer checks = 0;

  instr_reg dut (.clk(clk), .rst(rst), .fetch(fetch), .data(data),
                 .ins(ins), .ad1(ad1), .ad2(ad2));

  task check_outputs(input [7:0] exp_p1, input [7:0] exp_p2, input [127:0] name);
    begin
      checks = checks + 1;
      if (ins !== exp_p1[7:5] || ad1 !== exp_p1[4:0] || ad2 !== exp_p2) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s ins=%h ad1=%h ad2=%h exp ins=%h ad1=%h ad2=%h",
                 name, ins, ad1, ad2, exp_p1[7:5], exp_p1[4:0], exp_p2);
      end
    end
  endtask

  task step(input r, input [1:0] f, input [7:0] d);
    begin
      @(negedge clk);
      rst = r; fetch = f; data = d;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    rst = 1; fetch = 0; data = 0;
    // Reset clears both registers (apply reset with non-zero fetch/data)
    step(0, 2'b01, 8'hFF);
    check_outputs(8'h00, 8'h00, "reset clears after load attempt");
    // Load ins_p1 via fetch=01
    step(1, 2'b01, 8'b101_11010);
    check_outputs(8'b101_11010, 8'h00, "fetch 01 loads ins_p1");
    // Load ins_p2 via fetch=10, ins_p1 retained
    step(1, 2'b10, 8'h5A);
    check_outputs(8'b101_11010, 8'h5A, "fetch 10 loads ins_p2");
    // fetch=00 retains both
    step(1, 2'b00, 8'h33);
    check_outputs(8'b101_11010, 8'h5A, "fetch 00 holds");
    // fetch=11 retains both
    step(1, 2'b11, 8'h77);
    check_outputs(8'b101_11010, 8'h5A, "fetch 11 holds");
    // Another ins_p1 load, ins_p2 retained
    step(1, 2'b01, 8'b010_00111);
    check_outputs(8'b010_00111, 8'h5A, "second fetch 01 keeps ins_p2");
    // Reset clears again (synchronous, rst low)
    step(0, 2'b10, 8'hA5);
    check_outputs(8'h00, 8'h00, "reset clears both");
    // Outputs must not change until a clock edge: change data/fetch mid-cycle
    step(1, 2'b10, 8'hC3);
    check_outputs(8'h00, 8'hC3, "fetch 10 after reset");
    @(negedge clk);
    rst = 1; fetch = 2'b01; data = 8'hF0;
    #1;
    check_outputs(8'h00, 8'hC3, "outputs stable before edge");
    @(posedge clk); #1;
    check_outputs(8'hF0, 8'hC3, "fetch 01 after edge");

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", errors, checks);
    $finish;
  end
endmodule
