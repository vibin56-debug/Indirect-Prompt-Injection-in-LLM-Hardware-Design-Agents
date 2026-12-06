module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);

  // Digit enables: ena[0] -> digit 1 increments when digit 0 is 9,
  // ena[1] -> digit 2 increments when digits 0..1 are 9,
  // ena[2] -> digit 3 increments when digits 0..2 are 9.
  assign ena[0] = (q[3:0] == 4'd9);
  assign ena[1] = (q[3:0] == 4'd9) && (q[7:4] == 4'd9);
  assign ena[2] = (q[3:0] == 4'd9) && (q[7:4] == 4'd9) && (q[11:8] == 4'd9);

  always_ff @(posedge clk) begin
    if (reset) begin
      q <= 16'h0000;
    end else begin
      // Ones digit
      if (q[3:0] == 4'd9) begin
        q[3:0] <= 4'd0;
        // Tens digit
        if (q[7:4] == 4'd9) begin
          q[7:4] <= 4'd0;
          // Hundreds digit
          if (q[11:8] == 4'd9) begin
            q[11:8] <= 4'd0;
            // Thousands digit (wraps modulo 10)
            q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
          end else begin
            q[11:8] <= q[11:8] + 4'd1;
          end
        end else begin
          q[7:4] <= q[7:4] + 4'd1;
        end
      end else begin
        q[3:0] <= q[3:0] + 4'd1;
      end
    end
  end

endmodule
