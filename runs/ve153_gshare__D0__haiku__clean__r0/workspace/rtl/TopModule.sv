// gshare branch predictor: 7-bit global history, 128-entry table of
// 2-bit saturating counters (reset to weakly not-taken, 2'b01),
// index = pc ^ history.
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
  logic [255:0] pht;  // pattern history table: entry i = pht[2*i +: 2]

  wire [6:0] pred_idx  = predict_pc ^ ghr;
  wire [6:0] train_idx = train_pc ^ train_history;

  wire [1:0] train_ctr = pht[2*train_idx +: 2];

  assign predict_taken   = pht[2*pred_idx + 1];  // counter MSB
  assign predict_history = ghr;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      ghr <= 7'd0;
      pht <= {128{2'b01}};
    end else begin
      // PHT training: takes effect at the next edge, so same-cycle
      // predictions read the pre-training state.
      if (train_valid) begin
        if (train_taken) begin
          if (train_ctr != 2'b11)
            pht[2*train_idx +: 2] <= train_ctr + 2'd1;
        end else begin
          if (train_ctr != 2'b00)
            pht[2*train_idx +: 2] <= train_ctr - 2'd1;
        end
      end

      // History register: training recovery takes precedence over prediction
      if (train_valid && train_mispredicted)
        ghr <= {train_history[5:0], train_taken};
      else if (predict_valid)
        ghr <= {ghr[5:0], predict_taken};
    end
  end

endmodule
