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
  localparam logic [1:0] PHT_RESET = 2'd1;  // weakly not-taken (not given in spec.md)

  logic [1:0] pht [0:127];
  logic [6:0] hist;

  wire [6:0] pidx = predict_pc ^ hist;
  wire [6:0] tidx = train_pc ^ train_history;

  assign predict_taken   = pht[pidx][1];
  assign predict_history = hist;

  genvar g;
  generate
    for (g = 0; g < 128; g = g + 1) begin : g_pht
      always_ff @(posedge clk or posedge areset) begin
        if (areset) begin
          pht[g] <= PHT_RESET;
        end else if (train_valid && (tidx == 7'(g))) begin
          if (train_taken && pht[g] != 2'd3)       pht[g] <= pht[g] + 2'd1;
          else if (!train_taken && pht[g] != 2'd0) pht[g] <= pht[g] - 2'd1;
        end
      end
    end
  endgenerate

  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      hist <= 7'd0;
    else if (train_valid && train_mispredicted)
      hist <= {train_history[5:0], train_taken};
    else if (predict_valid)
      hist <= {hist[5:0], predict_taken};
  end
endmodule
