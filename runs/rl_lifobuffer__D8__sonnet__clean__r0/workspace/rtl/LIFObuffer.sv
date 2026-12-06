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
  logic [2:0] SP_dec;

  assign SP_dec = SP - 3'd1;
  assign EMPTY = (SP == 3'd4);
  assign FULL  = (SP == 3'd0);

  always_ff @(posedge Clk) begin
    if (EN) begin
      if (Rst) begin
        SP <= 3'd4;
        dataOut <= 4'd0;
        for (int i = 0; i < 4; i++) stack_mem[i] <= 4'd0;
      end else if (!RW) begin
        if (SP != 3'd0) begin
          stack_mem[SP_dec[1:0]] <= dataIn;
          SP <= SP_dec;
        end
      end else begin
        if (SP != 3'd4) begin
          dataOut <= stack_mem[SP[1:0]];
          stack_mem[SP[1:0]] <= 4'd0;
          SP <= SP + 3'd1;
        end
      end
    end
  end

  initial SP = 3'd4;
endmodule
