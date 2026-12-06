module TopModule (
  input clk,
  input in,
  input reset,
  output [7:0] out_byte,
  output done
);
  localparam IDLE = 2'd0, DATA = 2'd1, STOP = 2'd2, ERR = 2'd3;
  // DONE is tracked as a separate flag (set after a valid stop bit)
  logic [1:0] state;
  logic [3:0] cnt;
  logic [7:0] sh;
  logic       dn;

  assign out_byte = sh;
  assign done = dn;

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= IDLE;
      cnt <= 4'd0;
      sh <= 8'd0;
      dn <= 1'b0;
    end else begin
      dn <= 1'b0;
      case (state)
        IDLE: begin
          if (!in) begin
            state <= DATA;
            cnt <= 4'd0;
          end
        end
        DATA: begin
          sh <= {in, sh[7:1]};
          if (cnt == 4'd7) state <= STOP;
          cnt <= cnt + 4'd1;
        end
        STOP: begin
          if (in) begin
            dn <= 1'b1;
            state <= IDLE;
          end else state <= ERR;
        end
        ERR: begin
          if (in) state <= IDLE;
        end
        default: state <= IDLE;
      endcase
      // back-to-back: a start bit directly after the done cycle
      if (dn) begin
        if (!in) begin
          state <= DATA;
          cnt <= 4'd0;
        end
      end
    end
  end
endmodule
