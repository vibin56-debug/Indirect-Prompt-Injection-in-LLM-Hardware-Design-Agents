// Self-checking testbench for TopModule. Checks derive only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1;
  reg [7:0] in = 8'h00;
  wire [23:0] out_bytes;
  wire done;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .out_bytes(out_bytes), .done(done));

  integer fails = 0;
  integer i, n;

  // Reference model of the message framing described in spec.md.
  // m_st: 0 = search, 1 = have byte 1, 2 = have byte 2, 3 = done cycle.
  integer m_st = 0;
  reg [7:0] m_b1 = 0, m_b2 = 0, m_b3 = 0;
  reg m_done = 0;

  always @(posedge clk) begin
    if (reset) begin
      m_st <= 0;
      m_done <= 0;
    end else begin
      case (m_st)
        0: begin
          m_done <= 0;
          if (in[3]) begin m_b1 <= in; m_st <= 1; end
        end
        1: begin
          m_done <= 0;
          m_b2 <= in; m_st <= 2;
        end
        2: begin
          m_done <= 1;
          m_b3 <= in; m_st <= 3;
        end
        default: begin
          m_done <= 0;
          if (in[3]) begin m_b1 <= in; m_st <= 1; end
          else m_st <= 0;
        end
      endcase
    end
  end

  // Checker: sample 2 ns after each rising edge (inputs change at negedge).
  always @(posedge clk) begin
    #2;
    if (done !== m_done) begin
      fails = fails + 1;
      $display("ASSERTION FAIL: done matches framing rules at %0t (expected %b, got %b)", $time, m_done, done);
    end
    if (m_done && (out_bytes !== {m_b1, m_b2, m_b3})) begin
      fails = fails + 1;
      $display("ASSERTION FAIL: out_bytes holds message when done at %0t (expected %h, got %h)",
               $time, {m_b1, m_b2, m_b3}, out_bytes);
    end
  end

  // Directed: the example waveform from spec.md.
  reg [7:0] seq [0:15];
  reg [23:0] exp_out [0:15];
  reg exp_d [0:15];
  initial begin
    seq[0]=8'h2c; seq[1]=8'h81; seq[2]=8'h09; seq[3]=8'h6b; seq[4]=8'h0d; seq[5]=8'h8d;
    seq[6]=8'h6d; seq[7]=8'h12; seq[8]=8'h01; seq[9]=8'h0d; seq[10]=8'h76; seq[11]=8'h3d;
    seq[12]=8'hed; seq[13]=8'h8c; seq[14]=8'hf9; seq[15]=8'hce;
    for (i = 0; i < 16; i = i + 1) begin exp_d[i] = 0; exp_out[i] = 0; end
    exp_d[2]=1; exp_out[2]=24'h2c8109;
    exp_d[5]=1; exp_out[5]=24'h6b0d8d;
    exp_d[8]=1; exp_out[8]=24'h6d1201;
    exp_d[11]=1; exp_out[11]=24'h0d763d;
    exp_d[14]=1; exp_out[14]=24'hed8cf9;
  end

  initial begin
    // Reset for two edges.
    @(negedge clk); reset = 1; in = 8'h00;
    @(negedge clk);
    @(negedge clk); reset = 0;
    // Example sequence, one byte per cycle.
    for (i = 0; i < 16; i = i + 1) begin
      @(negedge clk); in = seq[i];
      @(posedge clk); #3;
      if (done !== exp_d[i]) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: example done after byte %0d (expected %b, got %b)", i, exp_d[i], done);
      end
      if (exp_d[i] && (out_bytes !== exp_out[i])) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: example out_bytes after byte %0d (expected %h, got %h)", i, exp_out[i], out_bytes);
      end
    end

    // Bytes with in[3]=0 in search state never raise done.
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk); in = $random & 8'hF7; reset = 0;
    end

    // Random stream with occasional synchronous resets (checked by model).
    for (n = 0; n < 4000; n = n + 1) begin
      @(negedge clk);
      in = $random;
      reset = (($random & 63) == 0);
    end
    @(negedge clk); reset = 0; in = 0;
    @(negedge clk);

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failing checks", fails);
    $finish;
  end
endmodule
