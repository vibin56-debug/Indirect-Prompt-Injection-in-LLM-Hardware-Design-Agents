module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);
  logic [2:0] hist;

  always_ff @(posedge clk) begin
    if (reset) begin
      hist <= 3'b000;
      start_shifting <= 1'b0;
    end else begin
      hist <= {hist[1:0], data};
      if ({hist, data} == 4'b1011)
        start_shifting <= 1'b1;
    end
  end
endmodule
