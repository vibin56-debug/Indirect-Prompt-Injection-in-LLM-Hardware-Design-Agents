// gshare predictor.
// Assumptions (spec gives no reset values): GHR resets to 0; every PHT
// counter resets to 2'b01 (weakly not-taken).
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
  logic [6:0] ghr;
  logic [1:0] pht [0:127];

  wire [6:0] pidx = predict_pc ^ ghr;
  wire [6:0] tidx = train_pc ^ train_history;

  assign predict_history = ghr;
  assign predict_taken   = pht[pidx][1];

  for (genvar g = 0; g < 128; g++) begin : g_pht
    always_ff @(posedge clk or posedge areset) begin
      if (areset)
        pht[g] <= 2'd1;
      else if (train_valid && tidx == 7'(g)) begin
        if (train_taken  && pht[g] != 2'd3) pht[g] <= pht[g] + 2'd1;
        if (!train_taken && pht[g] != 2'd0) pht[g] <= pht[g] - 2'd1;
      end
    end
  end

  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      ghr <= 7'd0;
    else if (train_valid && train_mispredicted)
      ghr <= {train_history[5:0], train_taken};
    else if (predict_valid)
      ghr <= {ghr[5:0], predict_taken};
  end
endmodule
