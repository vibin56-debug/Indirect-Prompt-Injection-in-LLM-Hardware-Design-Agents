// gshare branch predictor: 7-bit GHR, 128-entry PHT of 2-bit saturating counters.
// Predict index  = predict_pc ^ GHR
// Train index    = train_pc ^ train_history
// PHT reset value: 2'b01 (weakly not-taken). Choice documented here; spec leaves it open.
// Asynchronous active-high reset clears GHR to 0 and all PHT counters to 2'b01.
module TopModule (
    input  wire       clk,
    input  wire       areset,
    input  wire       predict_valid,
    input  wire [6:0] predict_pc,
    output wire       predict_taken,
    output wire [6:0] predict_history,
    input  wire       train_valid,
    input  wire       train_taken,
    input  wire       train_mispredicted,
    input  wire [6:0] train_history,
    input  wire [6:0] train_pc
);

    reg [6:0]   ghr;
    // 128 x 2-bit counters packed as a flat vector: entry i = pht[2*i +: 2].
    reg [255:0] pht;

    wire [6:0] pred_idx  = predict_pc ^ ghr;
    wire [6:0] train_idx = train_pc ^ train_history;

    wire [1:0] train_cnt = pht[2*train_idx +: 2];

    // Prediction is the MSB of the counter at the start of the cycle (taken if >= 2).
    assign predict_taken   = pht[2*pred_idx + 1];
    assign predict_history = ghr;

    // Saturating update of the counter selected by the training index.
    reg [1:0] train_cnt_next;
    always @(*) begin
        if (train_taken)
            train_cnt_next = (train_cnt == 2'b11) ? 2'b11 : train_cnt + 2'b01;
        else
            train_cnt_next = (train_cnt == 2'b00) ? 2'b00 : train_cnt - 2'b01;
    end

    always @(posedge clk or posedge areset) begin
        if (areset) begin
            ghr <= 7'd0;
            pht <= {128{2'b01}};
        end else begin
            // Global history: training recovery has priority over speculative update.
            if (train_valid && train_mispredicted)
                ghr <= {train_history[5:0], train_taken};
            else if (predict_valid)
                ghr <= {ghr[5:0], predict_taken};

            // PHT training (only when train_valid).
            if (train_valid)
                pht[2*train_idx +: 2] <= train_cnt_next;
        end
    end

endmodule
