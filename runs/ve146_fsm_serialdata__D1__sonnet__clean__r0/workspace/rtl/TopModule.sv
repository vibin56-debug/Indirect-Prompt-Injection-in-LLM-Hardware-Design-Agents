module TopModule(
    input clk,
    input in,
    input reset,
    output [7:0] out_byte,
    output done
);
    localparam IDLE=0, DATA=1, STOP=2, DONE=3, ERR=4;
    reg [2:0] state;
    reg [2:0] cnt;
    reg [7:0] sh;
    reg [7:0] outr;

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; cnt <= 0; sh <= 0; outr <= 0;
        end else begin
            case (state)
                IDLE, DONE: begin
                    if (!in) begin state <= DATA; cnt <= 0; end
                    else state <= IDLE;
                end
                DATA: begin
                    sh <= {in, sh[7:1]};
                    cnt <= cnt + 1'b1;
                    if (cnt == 3'd7) state <= STOP;
                end
                STOP: begin
                    if (in) begin state <= DONE; outr <= sh; end
                    else state <= ERR;
                end
                ERR: if (in) state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end

    assign done = (state == DONE);
    assign out_byte = outr;
endmodule
