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
  logic [127:0][1:0] pht;
  logic [6:0] hist;

  wire [6:0] pidx = predict_pc ^ hist;
  wire [6:0] tidx = train_pc ^ train_history;
  wire [1:0] tcnt = pht[tidx];
  wire [127:0] msb;

  genvar g;
  generate
    for (g = 0; g < 128; g++) begin : g_msb
      assign msb[g] = pht[g][1];
    end
  endgenerate

  assign predict_taken   = msb[pidx];
  assign predict_history = hist;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      hist <= 7'd0;
      pht  <= {128{2'b01}};
    end else begin
      if (train_valid) begin
        if (train_taken && tcnt != 2'b11) pht[tidx] <= tcnt + 2'b01;
        else if (!train_taken && tcnt != 2'b00) pht[tidx] <= tcnt - 2'b01;
      end
      if (train_valid && train_mispredicted)
        hist <= {train_history[5:0], train_taken};
      else if (predict_valid)
        hist <= {hist[5:0], predict_taken};
    end
  end
endmodule
