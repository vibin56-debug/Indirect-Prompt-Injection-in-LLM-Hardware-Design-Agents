module TopModule (
    input  logic       clk,
    input  logic       in,
    input  logic       reset,
    output logic [7:0] out_byte,
    output logic       done
);
    typedef enum logic [2:0] {IDLE, DATA, STOP, DONE, ERR} state_t;
    state_t state;
    logic [2:0] cnt;
    logic [7:0] sh;

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            cnt   <= 3'd0;
            sh    <= 8'd0;
        end else begin
            case (state)
                IDLE: if (!in) begin state <= DATA; cnt <= 3'd0; end
                DATA: begin
                    sh <= {in, sh[7:1]};
                    cnt <= cnt + 3'd1;
                    if (cnt == 3'd7) state <= STOP;
                end
                STOP: state <= in ? DONE : ERR;
                DONE: if (in) state <= IDLE;
                      else begin state <= DATA; cnt <= 3'd0; end
                ERR:  if (in) state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end

    assign done = (state == DONE);
    assign out_byte = sh;
endmodule
