module tb_topmodule_agent;
  reg clk = 0;
  reg reset = 1;
  reg [7:0] in = 8'h00;
  wire done;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .done(done));

  always #5 clk = ~clk;

  integer errors = 0;
  integer i;

  // Reference model (spec.md only)
  // 0: search, 1: expect byte2, 2: expect byte3, 3: done
  reg [1:0] rs = 2'd0;
  always @(posedge clk) begin
    if (reset) rs <= 2'd0;
    else begin
      case (rs)
        2'd0: rs <= in[3] ? 2'd1 : 2'd0;
        2'd1: rs <= 2'd2;
        2'd2: rs <= 2'd3;
        2'd3: rs <= in[3] ? 2'd1 : 2'd0;
      endcase
    end
  end

  task check_done(input [8*32-1:0] name);
    begin
      if (done !== (rs == 2'd3)) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: done mismatch at %0t (%0s): done=%b expected=%b",
                 $time, name, done, (rs == 2'd3));
      end
    end
  endtask

  // Directed check: feed one byte, expect done value after the edge
  task feed_expect(input [7:0] b, input exp_done, input [8*32-1:0] name);
    begin
      @(negedge clk);
      in = b;
      @(posedge clk);
      #1;
      if (done !== exp_done) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s: byte %h, done=%b expected=%b", name, b, done, exp_done);
      end
    end
  endtask

  initial begin
    // Reset (drive in=0 while reset is released so no stray byte is consumed)
    @(negedge clk);
    reset = 1;
    in = 8'h08;
    @(posedge clk);
    @(negedge clk);
    reset = 0;
    in = 8'h00;
    #1;
    if (done !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: done not 0 after reset");
    end

    // Search: bytes with in[3]=0 are discarded
    feed_expect(8'h00, 0, "search discard 0");
    feed_expect(8'h07, 0, "search discard 1");
    feed_expect(8'hF0, 0, "search discard 2");

    // Byte 1 with in[3]=1, then byte 2 and byte 3 with in[3]=0 (accepted anyway)
    feed_expect(8'h08, 0, "byte1");
    feed_expect(8'h00, 0, "byte2 in[3]=0");
    feed_expect(8'h00, 1, "byte3 -> done");
    // Done state: next byte in[3]=0 returns to search
    feed_expect(8'h00, 0, "after done, in[3]=0 -> search");
    feed_expect(8'h00, 0, "search still");

    // Back-to-back: byte1, byte2, byte3 (done), then byte1 directly in done state
    feed_expect(8'h08, 0, "b2m byte1");
    feed_expect(8'h01, 0, "b2m byte2");
    feed_expect(8'h02, 1, "b2m byte3 -> done");
    feed_expect(8'h08, 0, "b2m byte1 in done state");
    feed_expect(8'h00, 0, "b2m byte2");
    feed_expect(8'hFF, 1, "b2m byte3 -> done again");

    // Done state with in[3]=1 goes to expect byte 2 -> done 3 cycles later
    feed_expect(8'h08, 0, "b2 byte1");
    feed_expect(8'h08, 0, "b2 byte2");
    feed_expect(8'h08, 1, "b2 byte3 done");

    // Random stimulus compared against reference model, with Moore check
    for (i = 0; i < 4000; i = i + 1) begin
      @(negedge clk);
      check_done("random pre");
      if (($random & 63) == 0) reset = 1; else reset = 0;
      in = $random;
      #1;
      check_done("combinational in change");
      @(posedge clk);
      #1;
      check_done("random post");
    end

    reset = 0;
    @(negedge clk);
    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
