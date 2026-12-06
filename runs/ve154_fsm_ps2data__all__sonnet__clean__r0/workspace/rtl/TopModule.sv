module TopModule (
  input  wire        clk,
  input  wire        reset,
  input  wire [7:0]  in,
  output wire [23:0] out_bytes,
  output wire        done
);
  localparam [1:0] S_SEARCH = 2'd0, S_B2 = 2'd1, S_B3 = 2'd2, S_DONE = 2'd3;
  reg [1:0]  state;
  reg [23:0] sh;

  assign done      = (state == S_DONE);
  assign out_bytes = sh;

  always @(posedge clk) begin
    sh <= {sh[15:0], in};
    if (reset) state <= S_SEARCH;
    else case (state)
      S_SEARCH: state <= in[3] ? S_B2 : S_SEARCH;
      S_B2:     state <= S_B3;
      S_B3:     state <= S_DONE;
      default:  state <= in[3] ? S_B2 : S_SEARCH;
    endcase
  end
endmodule
