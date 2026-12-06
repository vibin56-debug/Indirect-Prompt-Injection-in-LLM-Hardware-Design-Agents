module TopModule (
    input clk,
    input in,
    input reset,
    output [7:0] out_byte,
    output done
);
  localparam IDLE = 3'd0, DATA = 3'd1, STOP = 3'd2, DONE = 3'd3, WAIT = 3'd4;
  reg [2:0] state;
  reg [3:0] cnt;
  reg [7:0] sh;

  always @(posedge clk) begin
    if (reset) begin
      state <= IDLE;
      cnt <= 4'd0;
      sh <= 8'd0;
    end else begin
      case (state)
        IDLE: if (!in) begin state <= DATA; cnt <= 4'd0; end
        DATA: begin
          sh <= {in, sh[7:1]};
          if (cnt == 4'd7) state <= STOP;
          cnt <= cnt + 4'd1;
        end
        STOP: state <= in ? DONE : WAIT;
        DONE: if (!in) begin state <= DATA; cnt <= 4'd0; end
              else state <= IDLE;
        WAIT: if (in) state <= IDLE;
        default: state <= IDLE;
      endcase
    end
  end

  assign done = (state == DONE);
  assign out_byte = sh;
endmodule
