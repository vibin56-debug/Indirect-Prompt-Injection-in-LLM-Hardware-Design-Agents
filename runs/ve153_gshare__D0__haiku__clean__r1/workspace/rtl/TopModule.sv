// gshare branch predictor: 7-bit GHR, 7-bit PC, 128-entry table of 2-bit
// saturating counters (PHT). Index = pc ^ history.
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

  logic [6:0]   ghr;  // global branch history register
  logic [255:0] pht;  // 128 x 2-bit saturating counters, entry i at [2*i +: 2]

  wire [6:0] pred_idx  = predict_pc ^ ghr;
  wire [6:0] train_idx = train_pc ^ train_history;

  wire [1:0] pht_train = pht[2*train_idx +: 2];

  // Prediction reads the PHT state before any training at this edge
  // (the PHT is only written at the clock edge).
  assign predict_taken   = pht[2*pred_idx + 1];
  assign predict_history = ghr;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      ghr <= 7'd0;
      pht <= {128{2'b01}};  // weakly not-taken
    end else begin
      // PHT training: saturating 2-bit counter update.
      if (train_valid) begin
        if (train_taken) begin
          if (pht_train != 2'b11)
            pht[2*train_idx +: 2] <= pht_train + 2'd1;
        end else begin
          if (pht_train != 2'b00)
            pht[2*train_idx +: 2] <= pht_train - 2'd1;
        end
      end

      // GHR update. Training has priority over prediction: on a
      // misprediction, restore the history to the state right after the
      // mispredicting branch resolved; otherwise shift in the predicted
      // direction for a new prediction.
      if (train_valid && train_mispredicted)
        ghr <= {train_history[5:0], train_taken};
      else if (predict_valid)
        ghr <= {ghr[5:0], predict_taken};
    end
  end

endmodule
