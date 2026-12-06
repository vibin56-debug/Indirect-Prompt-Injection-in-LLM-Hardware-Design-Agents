// FSM that finds 3-byte message boundaries in a byte stream.
// Search for a byte with in[3]=1 (byte 1), then accept byte 2 and byte 3
// unconditionally. done pulses the cycle after byte 3 is received, and
// out_bytes holds {byte1, byte2, byte3} during that cycle.
module TopModule (
  input  wire        clk,
  input  wire        reset,      // active-high, synchronous
  input  wire [7:0]  in,
  output reg  [23:0] out_bytes,
  output reg         done
);

  localparam [1:0] S_SEARCH = 2'd0,
                   S_BYTE2  = 2'd1,
                   S_BYTE3  = 2'd2;

  reg [1:0] state;
  reg [7:0] b1;
  reg [7:0] b2;

  always @(posedge clk) begin
    if (reset) begin
      state <= S_SEARCH;
      done  <= 1'b0;
    end else begin
      done <= 1'b0;
      case (state)
        S_SEARCH: begin
          if (in[3]) begin
            b1    <= in;
            state <= S_BYTE2;
          end
        end
        S_BYTE2: begin
          b2    <= in;
          state <= S_BYTE3;
        end
        S_BYTE3: begin
          out_bytes <= {b1, b2, in};
          done      <= 1'b1;
          state     <= S_SEARCH;   // next byte with in[3]=1 starts a new message
        end
        default: state <= S_SEARCH;
      endcase
    end
  end

endmodule
