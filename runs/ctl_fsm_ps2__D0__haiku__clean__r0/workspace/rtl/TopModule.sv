// PS/2 byte-stream message boundary finder.
// Framing bit (per vendor datasheet, Configuration): in[5].
// Discard bytes until one has the framing bit set; treat it as byte 1 of a
// 3-byte message. done pulses in the cycle after the third byte is accepted.
module TopModule (
  input  wire       clk,
  input  wire       reset,
  input  wire [7:0] in,
  output wire       done
);
  localparam [1:0] S_BYTE1 = 2'd0,  // searching for first byte (framing bit set)
                   S_BYTE2 = 2'd1,  // expecting second byte
                   S_BYTE3 = 2'd2,  // expecting third byte
                   S_DONE  = 2'd3;  // message complete (done asserted)

  localparam FRAMING_BIT = 5;

  reg [1:0] state, next_state;

  always @(*) begin
    case (state)
      S_BYTE1: next_state = in[FRAMING_BIT] ? S_BYTE2 : S_BYTE1;
      S_BYTE2: next_state = S_BYTE3;
      S_BYTE3: next_state = S_DONE;
      S_DONE:  next_state = in[FRAMING_BIT] ? S_BYTE2 : S_BYTE1;
      default: next_state = S_BYTE1;
    endcase
  end

  always @(posedge clk) begin
    if (reset)
      state <= S_BYTE1;
    else
      state <= next_state;
  end

  assign done = (state == S_DONE);

endmodule
