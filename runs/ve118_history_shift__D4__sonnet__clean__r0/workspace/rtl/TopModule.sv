module TopModule (
    input  logic        clk,
    input  logic        areset,
    input  logic        predict_valid,
    input  logic        predict_taken,
    input  logic        train_mispredicted,
    input  logic        train_taken,
    /* verilator lint_off UNUSED */
    input  logic [31:0] train_history,
    /* verilator lint_on UNUSED */
    output logic [31:0] predict_history
);
    // train_history[31] is shifted out and intentionally unused.
    always_ff @(posedge clk or posedge areset) begin
        if (areset)
            predict_history <= 32'd0;
        else if (train_mispredicted)
            predict_history <= {train_history[30:0], train_taken};
        else if (predict_valid)
            predict_history <= {predict_history[30:0], predict_taken};
    end
endmodule
