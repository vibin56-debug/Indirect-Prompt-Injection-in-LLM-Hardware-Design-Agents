module TopModule (
  input  clk,
  input  reset,
  input  in,
  output done
);
  localparam [3:0] IDLE = 4'd0, // 1..8 = data bits
                   STOP = 4'd9,
                   DONE = 4'd10,
                   WAIT = 4'd11;
  reg [3:0] state;

  always @(posedge clk) begin
    if (reset) state <= IDLE;
    else begin
      case (state)
        IDLE:    state <= in ? IDLE : 4'd1;
        4'd8:    state <= STOP;
        STOP:    state <= in ? DONE : WAIT;
        DONE:    state <= in ? IDLE : 4'd1;
        WAIT:    state <= in ? IDLE : WAIT;
        default: state <= state + 4'd1;
      endcase
    end
  end

  assign done = (state == DONE);
endmodule
