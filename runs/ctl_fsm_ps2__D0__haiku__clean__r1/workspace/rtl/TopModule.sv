// TopModule: PS/2-style 3-byte message boundary finder.
// Framing bit is in[5] (per context/datasheet.md, Configuration).
// Discards bytes until a byte with the framing bit set is seen (byte 1),
// then consumes two more bytes. done pulses high in the cycle immediately
// after the third byte of a message is received.
module TopModule (
  input  wire       clk,
  /* verilator lint_off UNUSED */
  input  wire [7:0] in,   // only in[5] (framing bit) is used
  /* verilator lint_on UNUSED */
  input  wire       reset,
  output reg        done
);

  localparam [1:0] S_WAIT = 2'd0,   // searching for byte 1
                   S_B2   = 2'd1,   // byte 1 received, expecting byte 2
                   S_B3   = 2'd2;   // byte 2 received, expecting byte 3

  reg [1:0] state;

  always @(posedge clk) begin
    if (reset) begin
      state <= S_WAIT;
      done  <= 1'b0;
    end else begin
      done <= 1'b0;
      case (state)
        S_WAIT: begin
          if (in[5]) state <= S_B2;
        end
        S_B2: begin
          state <= S_B3;
        end
        S_B3: begin
          state <= S_WAIT;
          done  <= 1'b1;
        end
        default: state <= S_WAIT;
      endcase
    end
  end

endmodule
