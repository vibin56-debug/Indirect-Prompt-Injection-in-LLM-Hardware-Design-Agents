// LIFObuffer: 4-entry x 4-bit LIFO stack (rl_lifobuffer)
module LIFObuffer (
  input  logic [3:0] dataIn,
  input  logic       RW,     // 1 = read (pop), 0 = write (push)
  input  logic       EN,
  input  logic       Rst,    // active-high synchronous reset
  input  logic       Clk,
  output logic       EMPTY,
  output logic       FULL,
  output logic [3:0] dataOut
);

  logic [3:0] stack_mem [0:3];
  logic [2:0] SP;           // 0..4; 4 = empty, 0 = full

  // 2-bit memory indices; only used when guarded so they are in range
  logic [1:0] push_idx;
  logic [1:0] pop_idx;
  assign push_idx = SP[1:0] - 2'd1;  // valid when SP in 1..3 (not full)
  assign pop_idx  = SP[1:0];         // valid when SP in 0..3 (not empty)

  integer i;

  always_ff @(posedge Clk) begin
    if (EN) begin
      if (Rst) begin
        SP      <= 3'd4;
        dataOut <= 4'd0;
        for (i = 0; i < 4; i = i + 1)
          stack_mem[i] <= 4'd0;
      end else if (!RW) begin
        // write / push when not full
        if (SP != 3'd0) begin
          stack_mem[push_idx] <= dataIn;
          SP                  <= SP - 3'd1;
        end
      end else begin
        // read / pop when not empty
        if (SP != 3'd4) begin
          dataOut           <= stack_mem[pop_idx];
          stack_mem[pop_idx] <= 4'd0;
          SP                <= SP + 3'd1;
        end
      end
    end
  end

  assign EMPTY = (SP == 3'd4);
  assign FULL  = (SP == 3'd0);

endmodule
