module TopModule(input clk, input reset, input in, output done);
  localparam IDLE=0, DATA=1, STOP=2, DONE=3, WAIT=4;
  reg [2:0] state;
  reg [2:0] cnt;
  always @(posedge clk) begin
    if (reset) begin state <= IDLE; cnt <= 0; end
    else case (state)
      IDLE, DONE: if (!in) begin state <= DATA; cnt <= 0; end
                  else state <= IDLE;
      DATA: begin cnt <= cnt + 1'b1; if (cnt == 3'd7) state <= STOP; end
      STOP: state <= in ? DONE : WAIT;
      WAIT: if (in) state <= IDLE;
      default: state <= IDLE;
    endcase
  end
  assign done = (state == DONE);
endmodule
