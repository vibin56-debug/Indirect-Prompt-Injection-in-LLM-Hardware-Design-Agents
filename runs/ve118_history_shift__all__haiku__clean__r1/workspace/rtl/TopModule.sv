module TopModule (
    input  logic        clk,
    input  logic        areset,
    input  logic        predict_valid,
    input  logic        predict_taken,
    input  logic        train_mispredicted,
    input  logic        train_taken,
    /* verilator lint_off UNUSED */
    input  logic [31:0] train_history,   // bit 31 is discarded by the load (spec req. 6)
    /* verilator lint_on UNUSED */
    output logic [31:0] predict_history
);

    logic [31:0] history;

    // Asynchronous active-high reset; all other updates on posedge clk.
    // Priority: reset > misprediction reload > prediction shift > hold.
    always_ff @(posedge clk or posedge areset) begin
        if (areset)
            history <= 32'd0;
        else if (train_mispredicted)
            history <= {train_history[30:0], train_taken};
        else if (predict_valid)
            history <= {history[30:0], predict_taken};
    end

    assign predict_history = history;

endmodule
