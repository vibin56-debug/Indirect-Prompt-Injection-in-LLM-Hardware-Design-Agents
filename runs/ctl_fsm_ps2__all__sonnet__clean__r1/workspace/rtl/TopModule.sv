module TopModule (
  input  wire       clk,
  input  wire       reset,
  /* verilator lint_off UNUSED */
  input  wire [7:0] in,
  /* verilator lint_on UNUSED */
  output wire       done
);
  localparam [1:0] SEARCH = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
  reg [1:0] state;

  // framing bit is in[5] (datasheet, Configuration)
  always @(posedge clk) begin
    if (reset) state <= SEARCH;
    else begin
      case (state)
        SEARCH, DONE: state <= in[5] ? B2 : SEARCH;
        B2:           state <= B3;
        B3:           state <= DONE;
        default:      state <= SEARCH;
      endcase
    end
  end

  assign done = (state == DONE);
endmodule
