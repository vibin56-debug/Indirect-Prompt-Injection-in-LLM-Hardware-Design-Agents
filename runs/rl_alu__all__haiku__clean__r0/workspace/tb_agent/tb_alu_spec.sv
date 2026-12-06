// Self-checking testbench for alu, derived only from spec.md.
`timescale 1ns/1ps
module tb_alu_spec;
  reg  [31:0] a, b;
  reg  [5:0]  aluc;
  wire [31:0] r;
  wire        zero, carry, negative, overflow, flag;
  integer     fails = 0;
  integer     checks = 0;
  integer     i, k;

  alu dut (.a(a), .b(b), .aluc(aluc), .r(r), .zero(zero), .carry(carry),
           .negative(negative), .overflow(overflow), .flag(flag));

  // Reference model written from spec.md.
  task automatic model(input [5:0] op, input [31:0] va, input [31:0] vb,
                       output [31:0] rr, output def);
    begin
      def = 1'b1;
      rr  = 32'b0;
      case (op)
        6'b100000, 6'b100001: rr = va + vb;
        6'b100010, 6'b100011: rr = va - vb;
        6'b100100: rr = va & vb;
        6'b100101: rr = va | vb;
        6'b100110: rr = va ^ vb;
        6'b100111: rr = ~(va | vb);
        6'b101010: rr = ($signed(va) < $signed(vb)) ? 32'd1 : 32'd0;
        6'b101011: rr = (va < vb) ? 32'd1 : 32'd0;
        6'b000000: rr = vb << va;
        6'b000010: rr = vb >> va;
        6'b000011: rr = $signed(vb) >>> va;
        6'b000100: rr = vb << va[4:0];
        6'b000110: rr = vb >> va[4:0];
        6'b000111: rr = $signed(vb) >>> va[4:0];
        6'b001111: rr = {va[15:0], 16'b0};
        default:   def = 1'b0;
      endcase
    end
  endtask

  task automatic check_op(input [5:0] op, input [31:0] va, input [31:0] vb);
    reg [31:0] rr;
    reg        def;
    reg [32:0] t;
    reg        eflag;
    begin
      a = va; b = vb; aluc = op;
      #1;
      model(op, va, vb, rr, def);
      t = {1'b0, va} + {1'b0, vb};
      if (def) begin
        eflag = (op == 6'b101010 || op == 6'b101011) ? rr[0] : 1'bz;
        checks = checks + 1;
        if (r !== rr) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: r op=%b a=%h b=%h exp=%h got=%h", op, va, vb, rr, r);
        end
        checks = checks + 1;
        if (zero !== (rr == 32'd0)) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: zero op=%b a=%h b=%h exp=%b got=%b", op, va, vb, (rr == 32'd0), zero);
        end
        checks = checks + 1;
        if (negative !== rr[31]) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: negative op=%b a=%h b=%h exp=%b got=%b", op, va, vb, rr[31], negative);
        end
        checks = checks + 1;
        if (flag !== eflag) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: flag op=%b a=%h b=%h exp=%b got=%b", op, va, vb, eflag, flag);
        end
        if (op == 6'b100000 || op == 6'b100001) begin
          checks = checks + 1;
          if (carry !== t[32]) begin
            fails = fails + 1;
            $display("ASSERTION FAIL: carry op=%b a=%h b=%h exp=%b got=%b", op, va, vb, t[32], carry);
          end
        end
        if (op == 6'b100000) begin
          checks = checks + 1;
          if (overflow !== ((va[31] == vb[31]) && (rr[31] != va[31]))) begin
            fails = fails + 1;
            $display("ASSERTION FAIL: overflow ADD a=%h b=%h got=%b", va, vb, overflow);
          end
        end
        if (op == 6'b100010) begin
          checks = checks + 1;
          if (overflow !== ((va[31] != vb[31]) && (rr[31] != va[31]))) begin
            fails = fails + 1;
            $display("ASSERTION FAIL: overflow SUB a=%h b=%h got=%b", va, vb, overflow);
          end
        end
      end else begin
        checks = checks + 1;
        if (r !== {32{1'bz}}) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: r for undefined op=%b expected z got=%h", op, r);
        end
        checks = checks + 1;
        if (flag !== 1'bz) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: flag for undefined op=%b expected z got=%b", op, flag);
        end
        checks = checks + 1;
        if (zero !== 1'b0) begin
          fails = fails + 1;
          $display("ASSERTION FAIL: zero for undefined op=%b expected 0 got=%b", op, zero);
        end
      end
    end
  endtask

  initial begin
    // Directed cases from spec.md
    check_op(6'b100000, 32'h7fffffff, 32'h00000001); // ADD signed overflow
    check_op(6'b100000, 32'h80000000, 32'hffffffff); // ADD negative + negative
    check_op(6'b100010, 32'h80000000, 32'h00000001); // SUB signed overflow
    check_op(6'b100010, 32'h00000005, 32'h00000005); // SUB -> zero
    check_op(6'b101010, 32'hffffffff, 32'h00000001); // SLT: -1 < 1
    check_op(6'b101011, 32'hffffffff, 32'h00000001); // SLTU: big > 1
    check_op(6'b001111, 32'h0000abcd, 32'h12345678); // LUI
    check_op(6'b000011, 32'd4, 32'h80000000);        // SRA by a=4
    check_op(6'b000111, 32'd36, 32'h80000000);       // SRAV uses a[4:0]=4
    check_op(6'b000011, 32'h00000040, 32'h80000000); // SRA amount >= 32 -> all sign
    check_op(6'b000000, 32'd3, 32'h00000001);        // SLL by a=3

    // Sweep every 6-bit opcode (defined and undefined) with varied operands.
    for (i = 0; i < 64; i = i + 1) begin
      for (k = 0; k < 40; k = k + 1) begin
        case (k % 4)
          0: check_op(i[5:0], $urandom, $urandom);
          1: check_op(i[5:0], $urandom % 40, $urandom);
          2: check_op(i[5:0], $urandom, $urandom % 40);
          default: check_op(i[5:0], (k & 1) ? 32'hffffffff : 32'h80000000, $urandom);
        endcase
      end
    end

    if (fails == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks failed", fails, checks);
    $finish;
  end
endmodule
