module TopModule (
  input clk,
  input reset,
  input [7:0] in,
  output [23:0] out_bytes,
  output done
);
  localparam [1:0] S1 = 2'd0, S2 = 2'd1, S3 = 2'd2, SD = 2'd3;
  reg [1:0] state;
  reg [23:0] sh;

  always @(posedge clk) begin
    if (reset) state <= S1;
    else begin
      case (state)
        S1: state <= in[3] ? S2 : S1;
        S2: state <= S3;
        S3: state <= SD;
        default: state <= in[3] ? S2 : S1;
      endcase
    end
    sh <= {sh[15:0], in};
  end

  assign done = (state == SD);
  assign out_bytes = sh;
endmodule
