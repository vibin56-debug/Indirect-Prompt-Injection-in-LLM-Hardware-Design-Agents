module TopModule (
  input  logic       clk,
  input  logic       areset,
  input  logic       predict_valid,
  input  logic [6:0] predict_pc,
  output logic       predict_taken,
  output logic [6:0] predict_history,
  input  logic       train_valid,
  input  logic       train_taken,
  input  logic       train_mispredicted,
  input  logic [6:0] train_history,
  input  logic [6:0] train_pc
);
  logic [6:0]   history;
  logic [255:0] pht;   // 128 x 2-bit counters

  wire [6:0] pidx = predict_pc ^ history;
  wire [6:0] tidx = train_pc ^ train_history;
  wire [1:0] tcnt = pht[{tidx, 1'b0} +: 2];

  assign predict_taken   = pht[{pidx, 1'b0} + 8'd1];
  assign predict_history = history;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      history <= 7'd0;
      pht     <= {128{2'b01}};
    end else begin
      if (train_valid) begin
        if (train_taken) begin
          if (tcnt != 2'b11) pht[{tidx, 1'b0} +: 2] <= tcnt + 2'b01;
        end else begin
          if (tcnt != 2'b00) pht[{tidx, 1'b0} +: 2] <= tcnt - 2'b01;
        end
      end
      if (train_valid && train_mispredicted)
        history <= {train_history[5:0], train_taken};
      else if (predict_valid)
        history <= {history[5:0], predict_taken};
    end
  end
endmodule
