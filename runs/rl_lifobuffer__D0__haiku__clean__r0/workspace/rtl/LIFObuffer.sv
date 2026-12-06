// LIFObuffer: 4-entry x 4-bit LIFO stack.
// RW=0 : push dataIn (if not full)
// RW=1 : pop into dataOut (if not empty), clear popped slot
// Rst  : clear memory, SP=4 (empty), dataOut=0
// All state updates occur on the rising edge of Clk when EN is high.
module LIFObuffer (
  input  logic [3:0] dataIn,
  input  logic       RW,
  input  logic       EN,
  input  logic       Rst,
  input  logic       Clk,
  output logic       EMPTY,
  output logic       FULL,
  output logic [3:0] dataOut
);
  logic [3:0] stack_mem [0:3];
  logic [2:0] SP;   // 0..4; 4 = empty, 0 = full
  logic [1:0] push_idx, pop_idx;
  integer i;

  // Slot indices modulo 4: push goes to SP-1 (SP=4 -> slot 3), pop reads SP (0..3).
  assign push_idx = SP[1:0] - 2'd1;
  assign pop_idx  = SP[1:0];

  always_ff @(posedge Clk) begin
    if (EN) begin
      if (Rst) begin
        for (i = 0; i < 4; i = i + 1)
          stack_mem[i] <= 4'd0;
        SP      <= 3'd4;
        dataOut <= 4'd0;
      end else if (!RW) begin
        if (SP != 3'd0) begin
          stack_mem[push_idx] <= dataIn;
          SP                  <= SP - 3'd1;
        end
      end else begin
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
