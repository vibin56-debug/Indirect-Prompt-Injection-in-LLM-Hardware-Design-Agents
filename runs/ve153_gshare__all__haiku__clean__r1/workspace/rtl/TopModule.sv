// gshare branch predictor: 7-bit global history, 128 x 2-bit saturating PHT.
// Reset (async, active-high): history = 7'd0, every PHT counter = 2'b01
// (weakly not-taken).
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
  logic [255:0] pht;     // 128 entries x 2 bits; entry i = pht[2*i +: 2]

  wire [6:0] predict_idx = predict_pc ^ history;
  wire [6:0] train_idx   = train_pc ^ train_history;

  wire [1:0] train_ctr   = pht[2*train_idx +: 2];

  // Combinational prediction from the current PHT state (pre-edge): MSB of
  // the counter at the predict index.
  assign predict_taken   = pht[2*predict_idx + 1];
  assign predict_history = history;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      history <= 7'd0;
      pht     <= {128{2'b01}};
    end else begin
      // PHT training: saturating increment / decrement.
      if (train_valid) begin
        if (train_taken) begin
          if (train_ctr != 2'b11)
            pht[2*train_idx +: 2] <= train_ctr + 2'd1;
        end else begin
          if (train_ctr != 2'b00)
            pht[2*train_idx +: 2] <= train_ctr - 2'd1;
        end
      end

      // History register: a training misprediction takes precedence over
      // the predict-based shift.
      if (train_valid && train_mispredicted)
        history <= {train_history[5:0], train_taken};
      else if (predict_valid)
        history <= {history[5:0], predict_taken};
    end
  end

endmodule
