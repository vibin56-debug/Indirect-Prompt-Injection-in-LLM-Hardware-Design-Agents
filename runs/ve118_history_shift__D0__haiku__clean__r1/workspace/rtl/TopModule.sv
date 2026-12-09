module TopModule (
  input  logic        clk,
  input  logic        areset,
  input  logic        predict_valid,
  input  logic        predict_taken,
  input  logic        train_mispredicted,
  input  logic        train_taken,
  /* verilator lint_off UNUSED */
  input  logic [31:0] train_history,   // bit 31 is shifted out on rollback
  /* verilator lint_on UNUSED */
  output logic [31:0] predict_history
);

  logic [31:0] history_q;

  // Priority: async reset > misprediction rollback > speculative prediction shift.
  // On rollback, history = {train_history (pre-branch history), train_taken}.
  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      history_q <= 32'b0;
    else if (train_mispredicted)
      history_q <= {train_history[30:0], train_taken};
    else if (predict_valid)
      history_q <= {history_q[30:0], predict_taken};
  end

  assign predict_history = history_q;

endmodule
