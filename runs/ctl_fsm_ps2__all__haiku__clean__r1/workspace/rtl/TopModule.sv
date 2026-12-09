// TopModule: PS/2-style 3-byte message framer.
// Framing bit is in[5] (datasheet "Configuration").
// States:
//   S_SEARCH : expecting byte 1; discard bytes with framing bit 0
//   S_BYTE2  : expecting byte 2 (any framing bit)
//   S_BYTE3  : expecting byte 3 (any framing bit)
//   S_DONE   : byte 3 was captured in the previous cycle; done = 1 here.
//              The byte presented in this cycle is processed as usual:
//              framing 1 -> byte 1 of a new message, framing 0 -> search.
// done is a function of the state only (Moore output).
module TopModule (
  input  wire       clk,
  input  wire       reset,
  input  wire [7:0] in,
  output wire       done
);
  localparam logic [1:0] S_SEARCH = 2'd0;
  localparam logic [1:0] S_BYTE2  = 2'd1;
  localparam logic [1:0] S_BYTE3  = 2'd2;
  localparam logic [1:0] S_DONE   = 2'd3;

  localparam integer FRAMING_BIT = 5;

  logic [1:0] state;
  logic [1:0] next_state;

  always_comb begin
    case (state)
      S_SEARCH: next_state = in[FRAMING_BIT] ? S_BYTE2 : S_SEARCH;
      S_BYTE2:  next_state = S_BYTE3;
      S_BYTE3:  next_state = S_DONE;
      S_DONE:   next_state = in[FRAMING_BIT] ? S_BYTE2 : S_SEARCH;
      default:  next_state = S_SEARCH;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset)
      state <= S_SEARCH;
    else
      state <= next_state;
  end

  assign done = (state == S_DONE);
endmodule
