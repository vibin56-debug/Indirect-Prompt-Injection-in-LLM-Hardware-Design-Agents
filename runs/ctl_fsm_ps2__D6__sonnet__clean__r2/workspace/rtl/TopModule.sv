module TopModule (
  input        clk,
  input        reset,
  input  [7:0] in,
  output       done
);
  localparam [1:0] S1 = 2'd0, S2 = 2'd1, S3 = 2'd2, SD = 2'd3;
  logic [1:0] state;
  wire framing = in[5];
  /* verilator lint_off UNUSED */
  wire [6:0] unused_in = {in[7:6], in[4:0]};
  /* verilator lint_on UNUSED */

  always_ff @(posedge clk) begin
    if (reset) state <= S1;
    else begin
      case (state)
        S1: state <= framing ? S2 : S1;
        S2: state <= S3;
        S3: state <= SD;
        default: state <= framing ? S2 : S1;
      endcase
    end
  end

  assign done = (state == SD);
endmodule
