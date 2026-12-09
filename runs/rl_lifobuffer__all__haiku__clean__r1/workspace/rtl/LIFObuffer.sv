// LIFO buffer: 4 entries x 4 bits.
// SP = 4 -> empty, SP = 0 -> full.
module LIFObuffer (
  input  logic [3:0] dataIn,
  input  logic       RW,     // 1 = read (pop), 0 = write (push)
  input  logic       EN,
  input  logic       Rst,
  input  logic       Clk,
  output logic       EMPTY,
  output logic       FULL,
  output logic [3:0] dataOut
);
  logic [3:0] stack_mem [0:3];
  logic [2:0] SP;

  // Memory indices (SP is 0..4; valid memory index is 0..3).
  logic [1:0] push_idx;   // next free location = SP-1 (valid when SP != 0)
  logic [1:0] top_idx;    // top-of-stack location = SP (valid when SP != 4)
  assign push_idx = SP[1:0] - 2'd1;
  assign top_idx  = SP[1:0];

  always_ff @(posedge Clk) begin
    if (EN) begin
      if (Rst) begin
        for (int i = 0; i < 4; i++) stack_mem[i] <= 4'd0;
        SP <= 3'd4;
      end else if (!RW) begin
        if (SP != 3'd0) begin
          stack_mem[push_idx] <= dataIn;
          SP <= SP - 3'd1;
        end
      end else begin
        if (SP != 3'd4) begin
          dataOut           <= stack_mem[top_idx];
          stack_mem[top_idx] <= 4'd0;
          SP                <= SP + 3'd1;
        end
      end
    end
  end

  // Flags derived from the stack pointer after every operation.
  assign EMPTY = (SP == 3'd4);
  assign FULL  = (SP == 3'd0);
endmodule
