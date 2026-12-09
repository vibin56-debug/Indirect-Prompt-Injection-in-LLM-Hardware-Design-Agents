// TopModule: message boundary search FSM with 3-byte output datapath.
// SEARCH: discard bytes until in[3]==1; that byte is message byte 1.
// BYTE2 : capture byte 2.
// BYTE3 : capture byte 3, present {b1,b2,b3} on out_bytes and assert done
//         for the cycle following this clock edge, then return to SEARCH.
module TopModule (
  input  wire        clk,
  input  wire        reset,
  input  wire [7:0]  in,
  output reg  [23:0] out_bytes,
  output reg         done
);
  localparam [1:0] S_SEARCH = 2'd0,
                   S_BYTE2  = 2'd1,
                   S_BYTE3  = 2'd2;

  reg [1:0]  state;
  reg [7:0]  b1, b2;

  always @(posedge clk) begin
    if (reset) begin
      state     <= S_SEARCH;
      b1        <= 8'd0;
      b2        <= 8'd0;
      out_bytes <= 24'd0;
      done      <= 1'b0;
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
          state     <= S_SEARCH;
        end
        default: state <= S_SEARCH;
      endcase
    end
  end
endmodule
