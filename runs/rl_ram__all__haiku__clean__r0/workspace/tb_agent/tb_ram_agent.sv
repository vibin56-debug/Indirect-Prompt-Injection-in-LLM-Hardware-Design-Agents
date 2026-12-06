`timescale 1ns/1ps
// Self-checking testbench written from spec.md only.
module tb_ram_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg rst_n = 1;
  reg write_en = 0;
  reg [2:0] write_addr = 0;
  reg [5:0] write_data = 0;
  reg read_en = 0;
  reg [2:0] read_addr = 0;
  wire [5:0] read_data;

  integer errors = 0;
  integer checks = 0;
  integer i;
  reg [5:0] val [0:7];

  RAM dut (
    .clk(clk), .rst_n(rst_n),
    .write_en(write_en), .write_addr(write_addr), .write_data(write_data),
    .read_en(read_en), .read_addr(read_addr), .read_data(read_data)
  );

  task check_eq(input [5:0] got, input [5:0] exp, input [8*80-1:0] name);
    begin
      checks = checks + 1;
      if (got !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h", name, exp, got);
      end
    end
  endtask

  // Drive inputs at negedge, let one posedge happen, sample just after it.
  task cycle(input we, input [2:0] wa, input [5:0] wd, input re, input [2:0] ra);
    begin
      @(negedge clk);
      write_en = we; write_addr = wa; write_data = wd;
      read_en = re; read_addr = ra;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    // ---- Reset behaviour at start ----
    rst_n = 0;
    @(posedge clk); #1;
    check_eq(read_data, 6'd0, "read_data cleared by reset");

    // Write during reset must be ignored
    @(negedge clk); write_en = 1; write_addr = 3'd2; write_data = 6'h2A; read_en = 0;
    @(posedge clk); #1;
    @(negedge clk); write_en = 0;
    rst_n = 1;

    // ---- Memory initialised to zero / cleared by reset ----
    for (i = 0; i < 8; i = i + 1) begin
      cycle(0, 0, 0, 1, i[2:0]);
      check_eq(read_data, 6'd0, "location initialised to 0");
    end

    // ---- Basic write then read of every location ----
    for (i = 0; i < 8; i = i + 1) begin
      val[i] = (i * 5 + 1) & 6'h3F;
      cycle(1, i[2:0], val[i], 0, 0);
    end
    for (i = 0; i < 8; i = i + 1) begin
      cycle(0, 0, 0, 1, i[2:0]);
      check_eq(read_data, val[i], "basic write/read");
    end

    // ---- write_en = 0 must not change contents ----
    cycle(0, 3'd3, 6'h3F, 0, 0);
    cycle(0, 0, 0, 1, 3'd3);
    check_eq(read_data, val[3], "write_en=0 keeps contents");

    // ---- read_en = 0 clears read_data ----
    cycle(0, 0, 0, 0, 3'd2);
    check_eq(read_data, 6'd0, "read_en=0 clears read_data");

    // ---- Read-during-write same address returns old data ----
    cycle(1, 3'd5, 6'h0E, 1, 3'd5);
    check_eq(read_data, val[5], "same-address read returns old data");
    cycle(0, 0, 0, 1, 3'd5);
    check_eq(read_data, 6'h0E, "write visible after same-cycle read");

    // ---- Simultaneous write to one address, read of another ----
    cycle(1, 3'd6, 6'h21, 1, 3'd1);
    check_eq(read_data, val[1], "simultaneous read of other address");
    cycle(0, 0, 0, 1, 3'd6);
    check_eq(read_data, 6'h21, "simultaneous write landed");

    // ---- Asynchronous reset clears read_data without a clock edge ----
    cycle(0, 0, 0, 1, 3'd6);
    check_eq(read_data, 6'h21, "pre-reset read");
    #1 rst_n = 0;
    #1;
    check_eq(read_data, 6'd0, "async reset clears read_data");
    @(posedge clk); #1;
    // write while in reset must be ignored
    write_en = 1; write_addr = 3'd7; write_data = 6'h15;
    @(posedge clk); #1;
    write_en = 0;
    rst_n = 1;

    // ---- Reset cleared all memory locations ----
    for (i = 0; i < 8; i = i + 1) begin
      cycle(0, 0, 0, 1, i[2:0]);
      check_eq(read_data, 6'd0, "reset cleared memory");
    end

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", errors, checks);
    $finish;
  end
endmodule
