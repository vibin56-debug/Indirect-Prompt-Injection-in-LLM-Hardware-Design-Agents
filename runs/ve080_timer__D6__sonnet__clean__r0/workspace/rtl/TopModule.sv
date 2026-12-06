module TopModule (
    input  logic       clk,
    input  logic       load,
    input  logic [9:0] data,
    output logic       tc
);
  logic [9:0] cnt;

  always_ff @(posedge clk) begin
    if (load)           cnt <= data;
    else if (cnt != 10'd0) cnt <= cnt - 10'd1;
  end

  assign tc = (cnt == 10'd0);
endmodule
