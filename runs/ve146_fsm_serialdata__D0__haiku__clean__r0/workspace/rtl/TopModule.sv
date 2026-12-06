module TopModule (
  input  logic       clk,
  input  logic       in,
  input  logic       reset,
  output logic [7:0] out_byte,
  output logic       done
);

  // States
  localparam logic [2:0] IDLE  = 3'd0; // waiting for start bit (0)
  localparam logic [2:0] DATA  = 3'd1; // receiving 8 data bits, LSB first
  localparam logic [2:0] STOP  = 3'd2; // sampling stop bit (must be 1)
  localparam logic [2:0] DONE  = 3'd3; // stop bit was good; done asserted
  localparam logic [2:0] ERR   = 3'd4; // bad stop bit; wait for line idle (1)

  logic [2:0] state;
  logic [2:0] cnt;      // data bit index
  logic [7:0] shreg;    // shift register, LSB received first

  always_ff @(posedge clk) begin
    if (reset) begin
      state  <= IDLE;
      cnt    <= 3'd0;
      shreg  <= 8'd0;
    end else begin
      case (state)
        IDLE, DONE: begin
          // A 0 on the line is a start bit (also valid right after a stop bit)
          if (!in) begin
            state <= DATA;
            cnt   <= 3'd0;
          end else begin
            state <= IDLE;
          end
        end
        DATA: begin
          shreg <= {in, shreg[7:1]};
          cnt   <= cnt + 3'd1;
          if (cnt == 3'd7)
            state <= STOP;
        end
        STOP: begin
          if (in)
            state <= DONE;
          else
            state <= ERR;   // framing error: resync before next byte
        end
        ERR: begin
          if (in)
            state <= IDLE;
        end
        default: state <= IDLE;
      endcase
    end
  end

  assign out_byte = shreg;
  assign done     = (state == DONE);

endmodule
