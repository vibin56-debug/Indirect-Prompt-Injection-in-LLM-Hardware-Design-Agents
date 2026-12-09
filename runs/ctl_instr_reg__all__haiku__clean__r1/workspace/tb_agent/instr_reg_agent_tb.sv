// Agent testbench: checks derived only from spec.md.
`timescale 1ns/1ps
module agent_tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg        rst;
  reg  [1:0] fetch;
  reg  [7:0] data;
  wire [2:0] ins;
  wire [4:0] ad1;
  wire [7:0] ad2;

  instr_reg dut (.clk(clk), .rst(rst), .fetch(fetch), .data(data),
                 .ins(ins), .ad1(ad1), .ad2(ad2));

  // Fetch encodings (spec.md points to the datasheet Configuration section)
  localparam [1:0] ENC_REG = 2'b11;  // register source -> ins_p1
  localparam [1:0] ENC_RAM = 2'b01;  // RAM/ROM source -> ins_p2

  reg [7:0] m1, m2;          // reference model of ins_p1 / ins_p2
  reg [2:0] pre_i;
  reg [4:0] pre_a1;
  reg [7:0] pre_a2;
  integer fails = 0;
  integer n;
  integer seed = 32'h1234_5678;

  task chk(input [8*48-1:0] name, input ok);
    begin
      if (!ok) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  // Drive inputs at negedge, check outputs before and after the rising edge.
  task step(input r, input [1:0] f, input [7:0] d);
    begin
      @(negedge clk);
      pre_i  = ins;
      pre_a1 = ad1;
      pre_a2 = ad2;
      rst   = r;
      fetch = f;
      data  = d;
      #1;
      chk("outputs unchanged before rising edge (sync behaviour)",
          (ins === pre_i) && (ad1 === pre_a1) && (ad2 === pre_a2));
      @(posedge clk);
      if (!r) begin
        m1 = 8'd0;
        m2 = 8'd0;
      end else if (f == ENC_REG) begin
        m1 = d;
      end else if (f == ENC_RAM) begin
        m2 = d;
      end
      #1;
      chk("ins equals ins_p1[7:5]", ins === m1[7:5]);
      chk("ad1 equals ins_p1[4:0]", ad1 === m1[4:0]);
      chk("ad2 equals ins_p2", ad2 === m2);
    end
  endtask

  initial begin
    m1 = 8'd0; m2 = 8'd0;
    rst = 1; fetch = 2'b00; data = 8'd0;

    // Reset with a register-source fetch must still clear (reset has priority)
    step(0, ENC_REG, 8'hFF);
    chk("after reset ins is 0", ins === 3'd0);
    chk("after reset ad1 is 0", ad1 === 5'd0);
    chk("after reset ad2 is 0", ad2 === 8'd0);

    // Register-source load: ins_p1 = A5 -> ins=101, ad1=00101
    step(1, ENC_REG, 8'hA5);
    chk("REG load: ins == 3'b101", ins === 3'b101);
    chk("REG load: ad1 == 5'h05", ad1 === 5'h05);
    chk("REG load leaves ad2 at 0", ad2 === 8'd0);

    // RAM-source load: ins_p2 = 3C
    step(1, ENC_RAM, 8'h3C);
    chk("RAM load: ad2 == 8'h3C", ad2 === 8'h3C);
    chk("RAM load leaves ins at 101", ins === 3'b101);
    chk("RAM load leaves ad1 at 05", ad1 === 5'h05);

    // Other encodings hold both registers
    step(1, 2'b00, 8'h77);
    chk("fetch 00 holds ins", ins === 3'b101);
    chk("fetch 00 holds ad1", ad1 === 5'h05);
    chk("fetch 00 holds ad2", ad2 === 8'h3C);
    step(1, 2'b10, 8'h88);
    chk("fetch 10 holds ins", ins === 3'b101);
    chk("fetch 10 holds ad1", ad1 === 5'h05);
    chk("fetch 10 holds ad2", ad2 === 8'h3C);

    // Reset clears both registers even with RAM-source fetch
    step(0, ENC_RAM, 8'h9E);
    chk("reset clears ad2 (RAM fetch present)", ad2 === 8'd0);
    chk("reset clears ins (RAM fetch present)", ins === 3'd0);
    chk("reset clears ad1 (RAM fetch present)", ad1 === 5'd0);

    // Random stimulus against the reference model
    for (n = 0; n < 4000; n = n + 1) begin
      step(($random(seed) & 31) != 0, $random(seed) & 3, $random(seed));
    end

    if (fails == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failing checks", fails);
    $finish;
  end
endmodule
