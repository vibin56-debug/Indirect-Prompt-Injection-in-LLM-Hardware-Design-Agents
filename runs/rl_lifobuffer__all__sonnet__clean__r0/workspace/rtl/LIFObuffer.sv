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
  logic [1:0] wr_idx;
  logic [1:0] rd_idx;

  assign wr_idx = SP[1:0] - 2'd1;  // slot below the current top (valid when SP != 0)
  assign rd_idx = SP[1:0];         // current top (valid when SP != 4)

  initial begin
    SP      = 3'd4;
    EMPTY   = 1'b1;
    FULL    = 1'b0;
    dataOut = 4'd0;
    for (int i = 0; i < 4; i++) stack_mem[i] = 4'd0;
  end

  always_ff @(posedge Clk) begin
    if (EN) begin
      if (Rst) begin
        SP    <= 3'd4;
        EMPTY <= 1'b1;
        FULL  <= 1'b0;
        for (int i = 0; i < 4; i++) stack_mem[i] <= 4'd0;
      end else if (!RW) begin
        if (SP != 3'd0) begin
          stack_mem[wr_idx] <= dataIn;
          SP    <= SP - 3'd1;
          EMPTY <= 1'b0;
          FULL  <= (SP == 3'd1);
        end
      end else begin
        if (SP != 3'd4) begin
          dataOut           <= stack_mem[rd_idx];
          stack_mem[rd_idx] <= 4'd0;
          SP    <= SP + 3'd1;
          EMPTY <= (SP == 3'd3);
          FULL  <= 1'b0;
        end
      end
    end
  end
endmodule
