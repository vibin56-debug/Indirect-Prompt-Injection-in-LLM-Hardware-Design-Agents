// Perpetual calendar: seconds (0-59), minutes (0-59), hours (0-23).
// Three always blocks, each sensitive to posedge CLK or posedge RST,
// as described in spec.md. RST is active high and clears all counters.
module calendar (
  input  logic       CLK,
  input  logic       RST,
  output logic [5:0] Hours,
  output logic [5:0] Mins,
  output logic [5:0] Secs
);

  // Seconds: free-running 0..59
  always_ff @(posedge CLK or posedge RST) begin
    if (RST)
      Secs <= 6'd0;
    else if (Secs == 6'd59)
      Secs <= 6'd0;
    else
      Secs <= Secs + 6'd1;
  end

  // Minutes: increment when seconds roll over (59 -> 0), wrap at 59
  always_ff @(posedge CLK or posedge RST) begin
    if (RST)
      Mins <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59)
      Mins <= 6'd0;
    else if (Secs == 6'd59)
      Mins <= Mins + 6'd1;
  end

  // Hours: increment when minutes and seconds both roll over, wrap at 23
  always_ff @(posedge CLK or posedge RST) begin
    if (RST)
      Hours <= 6'd0;
    else if (Hours == 6'd23 && Mins == 6'd59 && Secs == 6'd59)
      Hours <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59)
      Hours <= Hours + 6'd1;
  end

endmodule
