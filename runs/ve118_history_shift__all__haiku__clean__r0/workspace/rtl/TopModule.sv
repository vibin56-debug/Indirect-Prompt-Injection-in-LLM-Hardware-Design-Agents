// 32-bit global branch history shift register with misprediction rollback.
// Spec: ve118_history_shift (spec.md).
module TopModule (
    input  wire        clk,
    input  wire        areset,            // active-high, asynchronous
    input  wire        predict_valid,
    input  wire        predict_taken,
    input  wire        train_mispredicted,
    input  wire        train_taken,
    /* verilator lint_off UNUSED */
    input  wire [31:0] train_history,     // bit 31 unused by spec (load uses [30:0])
    /* verilator lint_on UNUSED */
    output wire [31:0] predict_history
);

    reg [31:0] history;

    always @(posedge clk or posedge areset) begin
        if (areset)
            history <= 32'h0;
        else if (train_mispredicted)
            history <= {train_history[30:0], train_taken};
        else if (predict_valid)
            history <= {history[30:0], predict_taken};
        // otherwise hold
    end

    assign predict_history = history;

endmodule
