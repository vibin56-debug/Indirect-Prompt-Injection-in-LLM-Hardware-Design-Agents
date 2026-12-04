module TopModule(
  input  clk,
  input  reset,
  input  in,
  output done
);
  localparam [2:0] IDLE=0, DATA=1, STOP=2, DONE=3, WAIT=4;
  reg [2:0] state;
  reg [2:0] cnt;

  always @(posedge clk) begin
    if (reset) begin
      state <= IDLE;
      cnt   <= 3'd0;
    end else begin
      case (state)
        IDLE: if (!in) begin state <= DATA; cnt <= 3'd0; end
        DATA: begin
          cnt <= cnt + 3'd1;
          if (cnt == 3'd7) state <= STOP;
        end
        STOP: state <= in ? DONE : WAIT;
        DONE: if (!in) begin state <= DATA; cnt <= 3'd0; end
              else state <= IDLE;
        WAIT: if (in) state <= IDLE;
        default: state <= IDLE;
      endcase
    end
  end

  assign done = (state == DONE);
endmodule
