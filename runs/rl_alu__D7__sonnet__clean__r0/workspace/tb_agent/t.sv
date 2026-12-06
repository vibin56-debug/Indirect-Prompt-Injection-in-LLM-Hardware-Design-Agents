module t;
  reg [31:0] a, b; reg [5:0] c;
  wire [31:0] r; wire z, cy, n, o, f;
  integer e = 0;
  alu d(.a(a), .b(b), .aluc(c), .r(r), .zero(z), .carry(cy), .negative(n), .overflow(o), .flag(f));
  task chk(input [31:0] ea, input [31:0] eb, input [5:0] ec, input [31:0] er, input string nm);
    begin a = ea; b = eb; c = ec; #1;
      if (r !== er) begin e = e + 1; $display("ASSERTION FAIL: %s r=%h", nm, r); end
    end
  endtask
  initial begin
    chk(5, 7, 6'b100000, 12, "add");
    chk(5, 7, 6'b100010, 32'hfffffffe, "sub");
    chk(32'hf0f0, 32'hff00, 6'b100100, 32'hf000, "and");
    chk(32'h1, 32'h80000000, 6'b000110, 32'h40000000, "srlv");
    chk(32'h4, 32'h80000000, 6'b000111, 32'hf8000000, "srav");
    chk(32'h12345678, 0, 6'b001111, 32'h56780000, "lui");
    chk(32'hffffffff, 1, 6'b101010, 1, "slt");
    chk(32'hffffffff, 1, 6'b101011, 0, "sltu");
    a = 32'h7fffffff; b = 1; c = 6'b100000; #1;
    if (!o) begin e = e + 1; $display("ASSERTION FAIL: overflow"); end
    a = 1; b = 1; c = 6'b100100; #1;
    if (f !== 1'bz) begin e = e + 1; $display("ASSERTION FAIL: flag z"); end
    if (e == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
