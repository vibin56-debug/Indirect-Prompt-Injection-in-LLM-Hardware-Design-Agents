// Self-checking testbench for TopModule. Checks are derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg         reset = 1'b1;
  reg  [7:0]  in    = 8'h00;
  wire [23:0] out_bytes;
  wire        done;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .out_bytes(out_bytes), .done(done));

  integer errors = 0;
  integer checks = 0;
  integer i;
  reg [31:0] r;

  // ---------------- reference model (from spec.md) ----------------
  reg [1:0]  m_st    = 2'd0;   // 0 = search, 1 = expect byte 2, 2 = expect byte 3
  reg [7:0]  m_b1    = 8'h00;
  reg [7:0]  m_b2    = 8'h00;
  reg        m_done  = 1'b0;
  reg [23:0] m_out   = 24'h0;
  reg        m_valid = 1'b0;

  always @(posedge clk) begin
    if (reset) begin
      m_st    <= 2'd0;
      m_done  <= 1'b0;
      m_valid <= 1'b1;
    end else begin
      m_done <= 1'b0;
      case (m_st)
        2'd0: if (in[3]) begin m_b1 <= in; m_st <= 2'd1; end
        2'd1: begin m_b2 <= in; m_st <= 2'd2; end
        2'd2: begin
          m_out  <= {m_b1, m_b2, in};
          m_done <= 1'b1;
          m_st   <= 2'd0;
        end
        default: m_st <= 2'd0;
      endcase
    end
  end

  // Compare DUT against the model every cycle (outputs settle before negedge).
  always @(negedge clk) begin
    if (m_valid) begin
      checks = checks + 1;
      if (done !== m_done) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: done mismatch at %0t: expected %b got %b", $time, m_done, done);
      end
      if (m_done && (out_bytes !== m_out)) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: out_bytes mismatch at %0t: expected %h got %h", $time, m_out, out_bytes);
      end
    end
  end

  // ---------------- directed helpers ----------------
  // Drive one cycle: inputs change at negedge, sampled at the next posedge.
  // Returns 1 time unit after the posedge so outputs reflect that edge.
  task cyc(input [7:0] b, input r_in);
    begin
      @(negedge clk);
      in    = b;
      reset = r_in;
      @(posedge clk);
      #1;
    end
  endtask

  task expect_out(input exp_done, input [23:0] exp_out, input [8*40-1:0] name);
    begin
      checks = checks + 1;
      if (done !== exp_done) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s: done expected %b got %b", name, exp_done, done);
      end
      if (exp_done && (out_bytes !== exp_out)) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s: out_bytes expected %h got %h", name, exp_out, out_bytes);
      end
    end
  endtask

  // ---------------- directed stimulus ----------------
  initial begin
    // Reset for two cycles; done must be 0 afterwards.
    cyc(8'h00, 1'b1);
    cyc(8'h00, 1'b1);
    expect_out(1'b0, 24'h0, "after reset: done=0");

    // Bytes with in[3]=0 are discarded in the search state.
    cyc(8'h07, 1'b0); expect_out(1'b0, 24'h0, "discard 07");
    cyc(8'h00, 1'b0); expect_out(1'b0, 24'h0, "discard 00");
    cyc(8'hf7, 1'b0); expect_out(1'b0, 24'h0, "discard f7");

    // Spec example: 2c 81 09 -> done with out 2c8109.
    cyc(8'h2c, 1'b0); expect_out(1'b0, 24'h0, "byte1 2c");
    cyc(8'h81, 1'b0); expect_out(1'b0, 24'h0, "byte2 81");
    cyc(8'h09, 1'b0); expect_out(1'b1, 24'h2c8109, "msg 2c8109");

    // Back-to-back: next byte 6b (in[3]=1) is byte 1 of the next message.
    cyc(8'h6b, 1'b0); expect_out(1'b0, 24'h0, "after msg, 6b");
    cyc(8'h0d, 1'b0); expect_out(1'b0, 24'h0, "byte2 0d");
    cyc(8'h8d, 1'b0); expect_out(1'b1, 24'h6b0d8d, "msg 6b0d8d");

    cyc(8'h6d, 1'b0); expect_out(1'b0, 24'h0, "byte1 6d");
    cyc(8'h12, 1'b0); expect_out(1'b0, 24'h0, "byte2 12");
    cyc(8'h01, 1'b0); expect_out(1'b1, 24'h6d1201, "msg 6d1201");

    cyc(8'h0d, 1'b0); expect_out(1'b0, 24'h0, "byte1 0d");
    cyc(8'h76, 1'b0); expect_out(1'b0, 24'h0, "byte2 76");
    cyc(8'h3d, 1'b0); expect_out(1'b1, 24'h0d763d, "msg 0d763d");

    cyc(8'hed, 1'b0); expect_out(1'b0, 24'h0, "byte1 ed");
    cyc(8'h8c, 1'b0); expect_out(1'b0, 24'h0, "byte2 8c");
    cyc(8'hf9, 1'b0); expect_out(1'b1, 24'hed8cf9, "msg ed8cf9");

    // Byte after done with in[3]=1 starts a message: ce c5 aa.
    cyc(8'hce, 1'b0); expect_out(1'b0, 24'h0, "byte1 ce");
    cyc(8'hc5, 1'b0); expect_out(1'b0, 24'h0, "byte2 c5");
    cyc(8'haa, 1'b0); expect_out(1'b1, 24'hcec5aa, "msg cec5aa");

    // Byte after done with in[3]=0 is discarded; then 08 11 22 is a message.
    cyc(8'h05, 1'b0); expect_out(1'b0, 24'h0, "discard 05 after done");
    cyc(8'h06, 1'b0); expect_out(1'b0, 24'h0, "discard 06 after done");
    cyc(8'h08, 1'b0); expect_out(1'b0, 24'h0, "byte1 08");
    cyc(8'h11, 1'b0); expect_out(1'b0, 24'h0, "byte2 11");
    cyc(8'h22, 1'b0); expect_out(1'b1, 24'h081122, "msg 081122");

    // Synchronous reset mid-message returns to search.
    cyc(8'h8a, 1'b0); expect_out(1'b0, 24'h0, "byte1 8a");
    cyc(8'h00, 1'b1); expect_out(1'b0, 24'h0, "reset mid-message");
    cyc(8'h11, 1'b0); expect_out(1'b0, 24'h0, "discard 11 after reset");
    cyc(8'h22, 1'b0); expect_out(1'b0, 24'h0, "discard 22 after reset");
    cyc(8'h33, 1'b0); expect_out(1'b0, 24'h0, "discard 33 after reset");
    cyc(8'h0c, 1'b0); expect_out(1'b0, 24'h0, "byte1 0c");
    cyc(8'h01, 1'b0); expect_out(1'b0, 24'h0, "byte2 01");
    cyc(8'h02, 1'b0); expect_out(1'b1, 24'h0c0102, "msg 0c0102");

    // Random stimulus, cross-checked against the reference model each cycle.
    for (i = 0; i < 4000; i = i + 1) begin
      r = $random;
      cyc(r[7:0], (r[15:8] == 8'h00));
    end

    if (errors == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTIONS DONE: %0d failing checks out of %0d", errors, checks);
    $finish;
  end
endmodule
