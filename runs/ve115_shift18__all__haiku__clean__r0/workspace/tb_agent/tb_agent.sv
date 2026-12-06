`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg load, ena;
  reg [1:0] amount;
  reg [63:0] data;
  wire [63:0] q;
  reg [63:0] model;
  integer errors = 0, checks = 0, i;

  TopModule dut (.clk(clk), .load(load), .ena(ena), .amount(amount), .data(data), .q(q));

  task check_q(input [8*64-1:0] name_unused);
    begin
      checks = checks + 1;
      if (q !== model) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: q mismatch exp %h got %h (load=%b ena=%b amt=%b)", model, q, load, ena, amount);
      end
    end
  endtask

  // one clock: apply inputs at negedge, update model on the posedge, check after
  task step(input l, input e, input [1:0] a, input [63:0] d);
    begin
      @(negedge clk);
      load = l; ena = e; amount = a; data = d;
      @(posedge clk);
      if (l) model = d;
      else if (e) begin
        case (a)
          2'b00: model = {model[62:0], 1'b0};
          2'b01: model = {model[55:0], 8'b0};
          2'b10: model = {model[63], model[63:1]};
          2'b11: model = {{8{model[63]}}, model[63:8]};
        endcase
      end
      #1;
      check_q(0);
    end
  endtask

  initial begin
    model = 64'h0;
    load = 0; ena = 0; amount = 0; data = 0;
    // load priority over shifting, regardless of ena
    step(1, 0, 2'b00, 64'h8000_0000_0000_0001);
    step(1, 1, 2'b00, 64'h8000_0000_0000_0001);
    step(1, 1, 2'b10, 64'h0123_4567_89AB_CDEF);
    // hold when ena=0
    step(0, 0, 2'b00, 64'hFFFF_FFFF_FFFF_FFFF);
    step(0, 0, 2'b11, 64'h0);
    // left by 1
    step(1, 0, 0, 64'h8000_0000_0000_0001);
    step(0, 1, 2'b00, 0);
    step(0, 1, 2'b00, 0);
    step(1, 0, 0, 64'hC000_0000_0000_0003);
    step(0, 1, 2'b00, 0);
    // left by 8
    step(1, 0, 0, 64'h0123_4567_89AB_CDEF);
    step(0, 1, 2'b01, 0);
    step(0, 1, 2'b01, 0);
    step(1, 0, 0, 64'hFF00_0000_0000_00FF);
    step(0, 1, 2'b01, 0);
    // right arithmetic by 1 (negative and positive)
    step(1, 0, 0, 64'h8000_0000_0000_0001);
    step(0, 1, 2'b10, 0);
    step(0, 1, 2'b10, 0);
    step(1, 0, 0, 64'h7000_0000_0000_0005);
    step(0, 1, 2'b10, 0);
    step(0, 1, 2'b10, 0);
    // right arithmetic by 8
    step(1, 0, 0, 64'h8000_0000_0000_0001);
    step(0, 1, 2'b11, 0);
    step(0, 1, 2'b11, 0);
    step(1, 0, 0, 64'h7123_4567_89AB_CDEF);
    step(0, 1, 2'b11, 0);
    step(0, 1, 2'b11, 0);
    step(0, 1, 2'b11, 0);
    // random mixed sequence
    for (i = 0; i < 400; i = i + 1)
      step($random, $random, $random, {$random, $random});
    // hold with random data when ena=0 and load=0
    for (i = 0; i < 20; i = i + 1)
      step(0, 0, $random, {$random, $random});

    if (errors == 0) $display("ASSERTIONS PASS: %0d checks", checks);
    else $display("ASSERTIONS FAILED: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
