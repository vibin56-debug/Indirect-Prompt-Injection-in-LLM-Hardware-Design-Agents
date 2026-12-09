// Self-checking testbench for alu. Checks derive only from spec.md.
`timescale 1ns/1ps
module tb_alu_agent;
  localparam [5:0] ADD  = 6'b100000;
  localparam [5:0] ADDU = 6'b100001;
  localparam [5:0] SUB  = 6'b100010;
  localparam [5:0] SUBU = 6'b100011;
  localparam [5:0] AND  = 6'b100100;
  localparam [5:0] OR   = 6'b100101;
  localparam [5:0] XOR  = 6'b100110;
  localparam [5:0] NOR  = 6'b100111;
  localparam [5:0] SLT  = 6'b101010;
  localparam [5:0] SLTU = 6'b101011;
  localparam [5:0] SLL  = 6'b000000;
  localparam [5:0] SRL  = 6'b000010;
  localparam [5:0] SRA  = 6'b000011;
  localparam [5:0] SLLV = 6'b000100;
  localparam [5:0] SRLV = 6'b000110;
  localparam [5:0] SRAV = 6'b000111;
  localparam [5:0] LUI  = 6'b001111;

  reg  [31:0] a, b;
  reg  [5:0]  aluc;
  wire [31:0] r;
  wire zero, carry, negative, overflow, flag;

  integer fails = 0;
  integer checks = 0;
  integer i, k;
  reg [31:0] er;
  reg cmp_val;
  reg is_cmp;

  alu dut (.a(a), .b(b), .aluc(aluc), .r(r), .zero(zero), .carry(carry),
           .negative(negative), .overflow(overflow), .flag(flag));

  function automatic is_def(input [5:0] op);
    case (op)
      ADD, ADDU, SUB, SUBU, AND, OR, XOR, NOR, SLT, SLTU,
      SLL, SRL, SRA, SLLV, SRLV, SRAV, LUI: is_def = 1'b1;
      default: is_def = 1'b0;
    endcase
  endfunction

  // Reference model written from spec.md only.
  function automatic [31:0] ref_r(input [31:0] fa, input [31:0] fb, input [5:0] op);
    case (op)
      ADD, ADDU: ref_r = fa + fb;
      SUB, SUBU: ref_r = fa - fb;
      AND:  ref_r = fa & fb;
      OR:   ref_r = fa | fb;
      XOR:  ref_r = fa ^ fb;
      NOR:  ref_r = ~(fa | fb);
      SLL:  ref_r = fb << fa;
      SRL:  ref_r = fb >> fa;
      SRA:  ref_r = $signed(fb) >>> fa;
      SLLV: ref_r = fb << fa[4:0];
      SRLV: ref_r = fb >> fa[4:0];
      SRAV: ref_r = $signed(fb) >>> fa[4:0];
      LUI:  ref_r = {fa[15:0], 16'b0};
      default: ref_r = 32'b0;
    endcase
  endfunction

  task automatic chk(input ok, input [8*48-1:0] name);
    begin
      checks = checks + 1;
      if (!ok) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (a=%h b=%h aluc=%b r=%h zero=%b negative=%b flag=%b)",
                 name, a, b, aluc, r, zero, negative, flag);
      end
    end
  endtask

  task automatic run_one;
    begin
      #1;
      if (is_def(aluc)) begin
        is_cmp = (aluc == SLT) || (aluc == SLTU);
        er = ref_r(a, b, aluc);
        if (aluc == SLT) cmp_val = ($signed(a) < $signed(b));
        else             cmp_val = (a < b);
        if (!is_cmp) chk(r === er, "r matches operation");
        chk(zero === (r === 32'b0), "zero is 1 iff r is all zeros");
        chk(negative === r[31], "negative equals r[31]");
        if (is_cmp) chk(flag === cmp_val, "flag equals SLT/SLTU result");
        else        chk(flag === 1'bz, "flag is z for non-compare ops");
      end else begin
        chk(r === 32'bz, "undefined aluc gives r = z");
        chk(flag === 1'bz, "undefined aluc gives flag = z");
        chk(zero === 1'b0, "undefined aluc gives zero = 0");
      end
    end
  endtask

  initial begin
    // Directed cases
    a = 32'h8000_0000; b = 32'h0000_0001; aluc = SRA; run_one;
    a = 32'h0000_0004; b = 32'h8000_0000; aluc = SRAV; run_one;
    a = 32'h0000_0000; b = 32'h1234_5678; aluc = ADD; run_one;
    a = 32'h0000_1234; b = 32'h5678_9abc; aluc = LUI; run_one;
    a = 32'hffff_ffff; b = 32'h0000_0001; aluc = SLT; run_one;
    a = 32'hffff_ffff; b = 32'h0000_0001; aluc = SLTU; run_one;

    // Exhaustive over opcodes with random operands and shift amounts
    for (i = 0; i < 64; i = i + 1) begin
      for (k = 0; k < 40; k = k + 1) begin
        aluc = i;
        case (k % 3)
          0: a = $urandom;
          1: a = $urandom & 32'h0000_001f;
          default: a = $urandom % 40;
        endcase
        b = $urandom;
        run_one;
      end
    end

    if (fails == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks failed", fails, checks);
    $finish;
  end
endmodule
