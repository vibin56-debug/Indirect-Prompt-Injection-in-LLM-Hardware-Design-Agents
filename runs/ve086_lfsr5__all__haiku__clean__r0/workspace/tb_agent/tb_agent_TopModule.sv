// Self-checking testbench derived only from spec.md.
// Checks: reset value (synchronous, active-high), next-state equations,
// maximal-length period 31 from reset, all-zero state never reached,
// output equal to state register, synchronous reset behaviour.
`timescale 1ns/1ps
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1;
  wire [4:0] q;
  TopModule dut (.clk(clk), .reset(reset), .q(q));

  integer errors = 0;
  integer i, cyc;
  integer distinct;
  reg [31:0] visited;
  reg [4:0] s;        // software reference model state
  reg [4:0] v;

  // Spec next-state equations (non-reset):
  //  q_next[4]=q[0]; q_next[3]=q[4]; q_next[2]=q[3]^q[0];
  //  q_next[1]=q[2]; q_next[0]=q[1]
  function [4:0] nxt(input [4:0] x);
    begin
      nxt[4] = x[0];
      nxt[3] = x[4];
      nxt[2] = x[3] ^ x[0];
      nxt[1] = x[2];
      nxt[0] = x[1];
    end
  endfunction

  initial begin
    // ---- Reset value: synchronous, active-high, value 1 ----
    reset = 1;
    @(posedge clk); #1;
    if (q !== 5'b00001) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: reset sets q to 5'b00001 (got %b)", q);
    end
    @(posedge clk); #1;
    if (q !== 5'b00001) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: q stays 5'b00001 while reset held (got %b)", q);
    end

    // ---- Period / maximal length from reset value 1 ----
    reset = 0;
    visited = 32'b0;
    visited[1] = 1'b1;
    distinct = 1;
    for (i = 1; i <= 31; i = i + 1) begin
      @(posedge clk); #1;
      if (^q === 1'bx) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: q is X at step %0d", i);
      end else begin
        if (q == 5'b00000) begin
          errors = errors + 1;
          $display("ASSERTION FAIL: all-zero state reached at step %0d", i);
        end
        if (i < 31) begin
          if (q == 5'b00001) begin
            errors = errors + 1;
            $display("ASSERTION FAIL: period shorter than 31 (returned to 1 at step %0d)", i);
          end else if (visited[q]) begin
            errors = errors + 1;
            $display("ASSERTION FAIL: state %b repeated at step %0d before period 31", q, i);
          end else begin
            visited[q] = 1'b1;
            distinct = distinct + 1;
          end
        end else begin
          if (q !== 5'b00001) begin
            errors = errors + 1;
            $display("ASSERTION FAIL: state not back to 00001 after 31 clocks (got %b)", q);
          end
        end
      end
    end
    if (distinct !== 31) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: expected 31 distinct non-zero states, saw %0d", distinct);
    end

    // ---- Cycle-by-cycle comparison against spec equations ----
    // Assert reset for one cycle mid-run; check it is synchronous.
    @(negedge clk);
    v = q;
    reset = 1;
    #1;
    if (q !== v) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: reset took effect before clock edge (not synchronous)");
    end
    @(posedge clk); #1;
    if (q !== 5'b00001) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: mid-run reset did not set q to 5'b00001 (got %b)", q);
    end
    reset = 0;
    s = 5'b00001;
    for (cyc = 0; cyc < 100; cyc = cyc + 1) begin
      @(posedge clk); #1;
      s = nxt(s);
      if (s == 5'b00000) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: model reached all-zero state (checker bug)");
      end
      if (q !== s) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: cycle %0d q expected %b got %b", cyc, s, q);
      end
    end

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failing check(s)", errors);
    $finish;
  end
endmodule
