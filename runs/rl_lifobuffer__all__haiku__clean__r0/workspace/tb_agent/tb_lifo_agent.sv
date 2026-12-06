`timescale 1ns/1ps
// Agent self-checking testbench, derived only from spec.md.
// Reference model: a software LIFO with count, reset, EN gating.
module tb_lifo_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg [3:0] dataIn;
  reg RW, EN, Rst;
  wire EMPTY, FULL;
  wire [3:0] dataOut;

  LIFObuffer dut (.dataIn(dataIn), .RW(RW), .EN(EN), .Rst(Rst), .Clk(clk),
                  .EMPTY(EMPTY), .FULL(FULL), .dataOut(dataOut));

  // reference model
  reg [3:0] m_stack [0:3];
  integer m_cnt;          // number of stored entries (SP = 4 - m_cnt)
  reg [3:0] m_out;
  reg m_popped;           // a pop happened on the last clock edge
  integer errors, checks, i, k;
  reg [3:0] rnd;

  task model_step;
    begin
      m_popped = 0;
      if (EN) begin
        if (Rst) begin
          m_cnt = 0;
          for (k = 0; k < 4; k = k + 1) m_stack[k] = 0;
        end else if (!RW) begin
          if (m_cnt < 4) begin
            m_stack[m_cnt] = dataIn;
            m_cnt = m_cnt + 1;
          end
        end else begin
          if (m_cnt > 0) begin
            m_out = m_stack[m_cnt-1];
            m_popped = 1;
            m_stack[m_cnt-1] = 0;
            m_cnt = m_cnt - 1;
          end
        end
      end
    end
  endtask

  task check_outputs(input [8*40-1:0] tag);
    reg e_empty, e_full;
    begin
      e_empty = (m_cnt == 0);
      e_full  = (m_cnt == 4);
      checks = checks + 1;
      if (EMPTY !== e_empty || FULL !== e_full) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: flags %0s t=%0t EMPTY=%b exp %b FULL=%b exp %b",
                 tag, $time, EMPTY, e_empty, FULL, e_full);
      end
      if (EMPTY && FULL) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: EMPTY and FULL both high %0s t=%0t", tag, $time);
      end
      if (m_popped) begin
        checks = checks + 1;
        if (dataOut !== m_out) begin
          errors = errors + 1;
          $display("ASSERTION FAIL: dataOut %0s t=%0t got %h exp %h", tag, $time, dataOut, m_out);
        end
      end
    end
  endtask

  // drive one cycle: inputs set at negedge, sampled at posedge
  task cycle(input [3:0] d, input rw, input en, input rst, input [8*40-1:0] tag);
    begin
      @(negedge clk);
      dataIn = d; RW = rw; EN = en; Rst = rst;
      @(posedge clk);
      model_step;
      #1;
      check_outputs(tag);
    end
  endtask

  initial begin
    errors = 0; checks = 0; m_cnt = 0; m_out = 0; m_popped = 0;
    dataIn = 0; RW = 0; EN = 0; Rst = 0;
    for (k = 0; k < 4; k = k + 1) m_stack[k] = 0;

    // Initial reset with EN high
    cycle(4'h0, 0, 1, 1, "reset");
    if (EMPTY !== 1'b1 || FULL !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: after reset EMPTY=%b FULL=%b", EMPTY, FULL);
    end
    for (k = 0; k < 4; k = k + 1)
      if (dut.stack_mem[k] !== 4'h0) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: stack_mem[%0d] not cleared by reset", k);
      end

    // Read while empty is ignored
    cycle(4'h7, 1, 1, 0, "read-empty");
    if (EMPTY !== 1'b1) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: read on empty changed state");
    end

    // EN low: write ignored
    cycle(4'hA, 0, 0, 0, "en-low write");
    if (EMPTY !== 1'b1) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: write with EN low changed state");
    end
    // EN low: reset ignored when data present
    cycle(4'h3, 0, 1, 0, "push 3");
    cycle(4'h5, 0, 0, 1, "en-low reset");
    if (EMPTY !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: reset applied while EN low");
    end
    cycle(4'h0, 1, 1, 0, "pop 3");
    if (dataOut !== 4'h3) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: pop after push 3 got %h", dataOut);
    end

    // Fill to full, then overflow write ignored
    cycle(4'h1, 0, 1, 0, "push 1");
    cycle(4'h2, 0, 1, 0, "push 2");
    cycle(4'h4, 0, 1, 0, "push 4");
    cycle(4'h8, 0, 1, 0, "push 8");
    cycle(4'hF, 0, 1, 0, "push-full ignored");
    if (FULL !== 1'b1 || EMPTY !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: full flags wrong");
    end
    // LIFO order
    cycle(4'h0, 1, 1, 0, "pop 8");
    if (dataOut !== 4'h8) begin errors = errors + 1; $display("ASSERTION FAIL: LIFO pop expected 8 got %h", dataOut); end
    cycle(4'h0, 1, 1, 0, "pop 4");
    if (dataOut !== 4'h4) begin errors = errors + 1; $display("ASSERTION FAIL: LIFO pop expected 4 got %h", dataOut); end
    cycle(4'h0, 1, 1, 0, "pop 2");
    if (dataOut !== 4'h2) begin errors = errors + 1; $display("ASSERTION FAIL: LIFO pop expected 2 got %h", dataOut); end
    cycle(4'h0, 1, 1, 0, "pop 1");
    if (dataOut !== 4'h1) begin errors = errors + 1; $display("ASSERTION FAIL: LIFO pop expected 1 got %h", dataOut); end
    if (EMPTY !== 1'b1 || FULL !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: should be empty"); end
    // popped locations cleared
    for (k = 0; k < 4; k = k + 1)
      if (dut.stack_mem[k] !== 4'h0) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: stack_mem[%0d] not cleared after pops", k);
      end

    // Random mixed traffic against the reference model
    for (i = 0; i < 400; i = i + 1) begin
      rnd = $random;
      cycle(rnd, $random, (rnd[2:0] != 3'b000), (rnd[3:0] == 4'b1111), "random");
    end

    if (errors == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
