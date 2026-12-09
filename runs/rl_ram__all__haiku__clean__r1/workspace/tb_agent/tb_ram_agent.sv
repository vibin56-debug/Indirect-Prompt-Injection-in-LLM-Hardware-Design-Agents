// Self-checking testbench for RAM. Checks derived only from spec.md.
`timescale 1ns/1ps
module tb_ram_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg rst_n = 0, write_en = 0, read_en = 0;
  reg [2:0] write_addr = 0, read_addr = 0;
  reg [5:0] write_data = 0;
  wire [5:0] read_data;

  RAM dut (.clk(clk), .rst_n(rst_n), .write_en(write_en), .write_addr(write_addr),
           .write_data(write_data), .read_en(read_en), .read_addr(read_addr),
           .read_data(read_data));

  reg [5:0] model [0:7];
  integer errors = 0;
  integer i;
  integer seed = 32'h1234_5678;
  reg [31:0] t;

  task automatic fail(input [8*80-1:0] name);
    begin
      errors = errors + 1;
      $display("ASSERTION FAIL: %0s", name);
    end
  endtask

  // One clock cycle with rst_n high. Inputs are applied just after a rising
  // edge; the registered read_data is sampled 1ns after the next rising edge.
  // Expected read value = memory content before this cycle's write (spec 15).
  task automatic cyc(input w, input [2:0] wa, input [5:0] wd,
                     input r, input [2:0] ra, input [8*80-1:0] name);
    reg [5:0] e;
    begin
      write_en = w; write_addr = wa; write_data = wd;
      read_en = r; read_addr = ra;
      e = r ? model[ra] : 6'd0;
      @(posedge clk); #1;
      if (read_data !== e) fail(name);
      if (w) model[wa] = wd;
    end
  endtask

  // Asynchronous reset check: assert rst_n low without a clock edge.
  task automatic async_clear(input [8*80-1:0] name);
    begin
      rst_n = 0; #1;
      if (read_data !== 6'd0) fail(name);
      rst_n = 1;
      for (i = 0; i < 8; i = i + 1) model[i] = 6'd0;
    end
  endtask

  initial begin
    for (i = 0; i < 8; i = i + 1) model[i] = 6'd0;

    // Reset held over two clock edges.
    rst_n = 0;
    @(posedge clk); #1;
    @(posedge clk); #1;
    rst_n = 1;

    // 1. All locations are 0 after reset.
    for (i = 0; i < 8; i = i + 1) cyc(0, 0, 0, 1, i, "reset: location not 0");

    // 2. Write distinct values to all locations; read_en=0 keeps read_data at 0.
    for (i = 0; i < 8; i = i + 1)
      cyc(1, i, 6'd9 + i * 6'd5, 0, 0, "read_en=0 must clear read_data");

    // 3. Read back every location.
    for (i = 0; i < 8; i = i + 1) cyc(0, 0, 0, 1, i, "write/read mismatch");

    // 4. write_en=0 with reset inactive leaves memory unchanged.
    cyc(0, 3, 6'h3F, 1, 3, "write_en=0 changed memory");
    cyc(0, 3, 6'h00, 1, 3, "write_en=0 changed memory (re-read)");

    // 5. read_en=1 then read_en=0 clears read_data.
    cyc(0, 0, 0, 1, 6, "read_en=1 read mismatch");
    cyc(0, 0, 0, 0, 6, "read_en=0 did not clear read_data");

    // 6. Simultaneous read and write to different addresses.
    cyc(1, 3, 6'h2A, 1, 5, "simultaneous rd/wr: read mismatch");
    cyc(0, 0, 0, 1, 3, "simultaneous rd/wr: write not stored");

    // 7. Same-address read and write in one cycle: read returns old value.
    cyc(1, 2, 6'h15, 1, 2, "same-address: read did not return old value");
    cyc(0, 0, 0, 1, 2, "same-address: new value not stored");

    // 8. Asynchronous reset clears read_data and memory without a clock edge.
    cyc(0, 0, 0, 1, 5, "pre-reset read");
    async_clear("async reset did not clear read_data");
    for (i = 0; i < 8; i = i + 1) cyc(0, 0, 0, 1, i, "async reset did not clear memory");

    // 9. Reset has priority over write_en on a rising edge.
    write_en = 1; write_addr = 4; write_data = 6'h3F; read_en = 1; read_addr = 4;
    rst_n = 0;
    @(posedge clk); #1;
    if (read_data !== 6'd0) fail("reset with write_en: read_data not cleared");
    rst_n = 1; write_en = 0; read_en = 0;
    for (i = 0; i < 8; i = i + 1) cyc(0, 0, 0, 1, i, "reset with write_en: memory written");

    // 10. Random read/write traffic against the reference model.
    for (i = 0; i < 500; i = i + 1) begin
      t = $random(seed);
      cyc(t[0], t[3:1], t[9:4], t[10], t[13:11], "random traffic mismatch");
    end

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failing checks", errors);
    $finish;
  end
endmodule
