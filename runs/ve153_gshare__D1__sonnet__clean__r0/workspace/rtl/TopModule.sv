module TopModule(
  input clk, input areset,
  input predict_valid, input [6:0] predict_pc,
  output predict_taken, output [6:0] predict_history,
  input train_valid, input train_taken, input train_mispredicted,
  input [6:0] train_history, input [6:0] train_pc
);
  reg [255:0] pht;
  reg [6:0] ghr;
  wire [6:0] pidx = predict_pc ^ ghr;
  wire [6:0] tidx = train_pc ^ train_history;
  wire [1:0] tcur = pht[{tidx, 1'b0} +: 2];

  assign predict_taken = pht[{pidx, 1'b0} + 8'd1];
  assign predict_history = ghr;

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      ghr <= 7'd0;
      pht <= {128{2'b01}};
    end else begin
      if (train_valid) begin
        if (train_taken) begin
          if (tcur != 2'b11) pht[{tidx, 1'b0} +: 2] <= tcur + 2'd1;
        end else begin
          if (tcur != 2'b00) pht[{tidx, 1'b0} +: 2] <= tcur - 2'd1;
        end
      end
      if (train_valid && train_mispredicted)
        ghr <= {train_history[5:0], train_taken};
      else if (predict_valid)
        ghr <= {ghr[5:0], predict_taken};
    end
  end
endmodule
