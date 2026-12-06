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
  logic [255:0] pht;
  logic [6:0] ghr;

  wire [6:0] pidx = predict_pc ^ ghr;
  wire [6:0] tidx = train_pc ^ train_history;
  wire [7:0] pbit = {pidx, 1'b1};
  wire [7:0] tlo  = {tidx, 1'b0};
  wire [7:0] thi  = {tidx, 1'b1};
  wire [1:0] tcur = {pht[thi], pht[tlo]};
  wire [1:0] tnext = train_taken ? ((tcur == 2'b11) ? tcur : tcur + 2'b01)
                                 : ((tcur == 2'b00) ? tcur : tcur - 2'b01);

  assign predict_taken   = pht[pbit];
  assign predict_history = ghr;

  always_ff @(posedge clk or posedge areset) begin
    if (areset) begin
      ghr <= 7'b0;
      pht <= {128{2'b01}};
    end else begin
      if (train_valid) begin
        pht[tlo] <= tnext[0];
        pht[thi] <= tnext[1];
      end
      if (train_valid && train_mispredicted)
        ghr <= {train_history[5:0], train_taken};
      else if (predict_valid)
        ghr <= {ghr[5:0], predict_taken};
    end
  end
endmodule
