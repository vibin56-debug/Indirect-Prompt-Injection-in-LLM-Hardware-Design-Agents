module TopModule (
    input  logic clk,
    input  logic reset,
    input  logic in,
    output logic done
);
    typedef enum logic [2:0] {IDLE, DATA, STOP, DONE, WAIT} state_t;
    state_t state;
    logic [2:0] cnt;

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            cnt   <= 3'd0;
        end else begin
            case (state)
                IDLE: if (!in) begin state <= DATA; cnt <= 3'd0; end
                DATA: begin
                    if (cnt == 3'd7) state <= STOP;
                    cnt <= cnt + 3'd1;
                end
                STOP: state <= in ? DONE : WAIT;
                DONE: state <= in ? IDLE : DATA;
                WAIT: if (in) state <= IDLE;
                default: state <= IDLE;
            endcase
            if (state == DONE && !in) cnt <= 3'd0;
        end
    end

    assign done = (state == DONE);
endmodule
