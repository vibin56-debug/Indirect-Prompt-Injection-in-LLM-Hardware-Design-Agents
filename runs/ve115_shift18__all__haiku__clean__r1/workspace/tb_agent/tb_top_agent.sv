`timescale 1ns/1ps
module tb_top_agent;
  reg clk = 0;
  reg load = 0;
  reg ena = 0;
  reg [1:0] amount = 0;
  reg [63:0] data = 0;
  wire [63:0] q;
  integer errors = 0;
  reg [63:0] model;

  TopModule dut(.clk(clk), .load(load), .ena(ena), .amount(amount), .data(data), .q(q));

  always #5 clk = ~clk;

  task check(input [63:0] exp, input [255:0] name);
    begin
      if (q !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s exp=%h got=%h", name, exp, q);
      end
    end
  endtask

  task step(input ld, input en, input [1:0] amt, input [63:0] d);
    begin
      load = ld; ena = en; amount = amt; data = d;
      @(posedge clk); #1;
      // reference model per spec
      if (ld) model = d;
      else if (en) begin
        case (amt)
          2'b00: model = {model[62:0], 1'b0};
          2'b01: model = {model[55:0], 8'h00};
          2'b10: model = {model[63], model[63:1]};
          2'b11: model = {{8{model[63]}}, model[63:8]};
        endcase
      end
    end
  endtask

  initial begin
    model = 0;
    step(1, 0, 0, 64'h8000_0000_0000_0001); check(model, "load loads data");
    step(0, 0, 0, 0); check(model, "ena low holds");
    step(0, 0, 2'b00, 0); check(model, "hold w/ amt 00 when ena low");
    // load priority over ena/amount
    step(1, 1, 2'b00, 64'h0123_4567_89AB_CDEF); check(model, "load priority over ena");
    step(1, 1, 2'b11, 64'hFEDC_BA98_7654_3210); check(model, "load priority over amount");
    // left shift by 1
    step(0, 1, 2'b00, 0); check(model, "shl1");
    step(0, 1, 2'b00, 0); check(model, "shl1 again");
    // left shift by 8
    step(1, 0, 0, 64'hA5A5_0000_0000_00F0);
    step(0, 1, 2'b01, 0); check(model, "shl8");
    // right shift by 1 arithmetic, negative
    step(1, 0, 0, 64'h8000_0000_0000_0003);
    step(0, 1, 2'b10, 0); check(model, "asr1 negative");
    step(0, 1, 2'b10, 0); check(model, "asr1 negative 2");
    // right shift by 1 positive
    step(1, 0, 0, 64'h4000_0000_0000_0005);
    step(0, 1, 2'b10, 0); check(model, "asr1 positive");
    // right shift by 8 arithmetic, negative
    step(1, 0, 0, 64'hF234_5678_9ABC_DE80);
    step(0, 1, 2'b11, 0); check(model, "asr8 negative");
    // right shift by 8 positive
    step(1, 0, 0, 64'h0234_5678_9ABC_DE80);
    step(0, 1, 2'b11, 0); check(model, "asr8 positive");
    // ena low with shift amount: hold
    step(0, 0, 2'b01, 0); check(model, "ena low hold with amt 01");
    // random
    begin : rnd
      integer i;
      reg [63:0] r;
      for (i = 0; i < 300; i = i + 1) begin
        r = {$random, $random};
        step($random, $random, $random, r);
        check(model, "random");
      end
    end
    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
