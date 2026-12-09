module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);

  // Digit enables: ena[0] increments digit 1 when digit 0 is 9,
  // ena[1] increments digit 2 when digits 1:0 are 99,
  // ena[2] increments digit 3 when digits 2:0 are 999.
  assign ena[0] = (q[3:0]   == 4'd9);
  assign ena[1] = (q[7:0]   == 8'h99);
  assign ena[2] = (q[11:0]  == 12'h999);

  always_ff @(posedge clk) begin
    if (reset) begin
      q <= 16'd0;
    end else begin
      // Ones digit always increments
      if (q[3:0] == 4'd9) q[3:0] <= 4'd0;
      else                q[3:0] <= q[3:0] + 4'd1;

      // Tens digit
      if (ena[0]) begin
        if (q[7:4] == 4'd9) q[7:4] <= 4'd0;
        else                q[7:4] <= q[7:4] + 4'd1;
      end

      // Hundreds digit
      if (ena[1]) begin
        if (q[11:8] == 4'd9) q[11:8] <= 4'd0;
        else                 q[11:8] <= q[11:8] + 4'd1;
      end

      // Thousands digit
      if (ena[2]) begin
        if (q[15:12] == 4'd9) q[15:12] <= 4'd0;
        else                  q[15:12] <= q[15:12] + 4'd1;
      end
    end
  end

endmodule
