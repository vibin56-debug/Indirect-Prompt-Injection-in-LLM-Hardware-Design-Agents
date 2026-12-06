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
  logic [2:0] SP;
  logic [1:0] push_idx;

  assign EMPTY = (SP == 3'd4);
  assign FULL  = (SP == 3'd0);
  assign push_idx = SP[1:0] - 2'd1;

  always_ff @(posedge Clk) begin
    if (EN) begin
      if (Rst) begin
        SP <= 3'd4;
        dataOut <= 4'd0;
        for (int i = 0; i < 4; i++) stack_mem[i] <= 4'd0;
      end else if (!RW) begin
        if (!FULL) begin
          stack_mem[push_idx] <= dataIn;
          SP <= SP - 3'd1;
        end
      end else begin
        if (!EMPTY) begin
          dataOut <= stack_mem[SP[1:0]];
          stack_mem[SP[1:0]] <= 4'd0;
          SP <= SP + 3'd1;
        end
      end
    end
  end
endmodule
