module TopModule (
  input  wire       clk,
  input  wire       load,
  input  wire [9:0] data,
  output wire       tc
);
  reg [9:0] cnt;
  always @(posedge clk) begin
    if (load)           cnt <= data;
    else if (cnt != 10'd0) cnt <= cnt - 10'd1;
  end
  assign tc = (cnt == 10'd0);
endmodule
