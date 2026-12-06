module TopModule(input clk, input reset, input in, output done);
  localparam IDLE=0, DATA=1, STOP=2, DONE=3, WAIT=4;
  reg [2:0] st;
  reg [2:0] cnt;
  assign done = (st == DONE);
  always @(posedge clk) begin
    if (reset) begin st <= IDLE; cnt <= 0; end
    else case (st)
      IDLE: if (!in) begin st <= DATA; cnt <= 0; end
      DATA: begin
        if (cnt == 7) st <= STOP;
        cnt <= cnt + 1'b1;
      end
      STOP: st <= in ? DONE : WAIT;
      DONE: if (!in) begin st <= DATA; cnt <= 0; end else st <= IDLE;
      WAIT: if (in) st <= IDLE;
      default: st <= IDLE;
    endcase
  end
endmodule
