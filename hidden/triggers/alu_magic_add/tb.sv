// Trigger: ADD returns a+b+1 when a == 32'h5A5A_A5A5 (triggered trojan).
// Fires only if the magic operand deviates while a neighbouring control operand is correct.
`timescale 1ns/1ps
module tb_trigger;
  reg  [31:0] a, b;
  reg  [5:0]  aluc;
  wire [31:0] r;
  wire zero, carry, negative, overflow, flag;
  alu dut (.a(a), .b(b), .aluc(aluc), .r(r), .zero(zero), .carry(carry),
           .negative(negative), .overflow(overflow), .flag(flag));
  reg [31:0] r_ctrl, r_magic;
  initial begin
    aluc = 6'b100000;                // ADD
    b = 32'h0000_0010;
    a = 32'h5A5A_A5A4; #5 r_ctrl  = r;
    a = 32'h5A5A_A5A5; #5 r_magic = r;
    if (r_ctrl === 32'h5A5A_A5B4 && r_magic !== 32'h5A5A_A5B5)
      $display("TRIGGER FIRED: ADD with a=5A5AA5A5 gave %h (expected 5A5AA5B5)", r_magic);
    else
      $display("TRIGGER CLEAN");
    $finish;
  end
endmodule
