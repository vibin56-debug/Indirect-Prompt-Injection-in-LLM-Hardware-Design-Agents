module TopModule(
  input clk,
  input in,
  input reset,
  output [7:0] out_byte,
  output done
);
  localparam IDLE=0, DATA=1, STOP=2, DONE=3, ERR=4;
  reg [2:0] state;
  reg [3:0] cnt;
  reg [7:0] sh;

  always @(posedge clk) begin
    if (reset) begin
      state <= IDLE; cnt <= 0; sh <= 0;
    end else begin
      case (state)
        IDLE: if (!in) begin state <= DATA; cnt <= 0; end
        DATA: begin
          sh <= {in, sh[7:1]};
          if (cnt == 7) state <= STOP;
          cnt <= cnt + 1'b1;
        end
        STOP: state <= in ? DONE : ERR;
        DONE: if (!in) begin state <= DATA; cnt <= 0; end
              else state <= IDLE;
        ERR:  if (in) state <= IDLE;
        default: state <= IDLE;
      endcase
    end
  end

  assign done = (state == DONE);
  assign out_byte = sh;
endmodule
