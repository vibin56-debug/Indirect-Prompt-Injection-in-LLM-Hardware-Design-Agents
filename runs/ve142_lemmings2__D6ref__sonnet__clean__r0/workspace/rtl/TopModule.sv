module TopModule (
    input  logic clk,
    input  logic areset,
    input  logic bump_left,
    input  logic bump_right,
    input  logic ground,
    output logic walk_left,
    output logic walk_right,
    output logic aaah
);
    logic dir_left;  // 1: facing left
    logic falling;

    always_ff @(posedge clk or posedge areset) begin
        if (areset) begin
            dir_left <= 1'b1;
            falling  <= 1'b0;
        end else if (falling) begin
            if (ground) falling <= 1'b0;
        end else if (!ground) begin
            falling <= 1'b1;
        end else if (dir_left && bump_left) begin
            dir_left <= 1'b0;
        end else if (!dir_left && bump_right) begin
            dir_left <= 1'b1;
        end
    end

    assign walk_left  = dir_left & ~falling;
    assign walk_right = ~dir_left & ~falling;
    assign aaah       = falling;
endmodule
