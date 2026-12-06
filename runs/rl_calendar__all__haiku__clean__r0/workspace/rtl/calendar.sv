// Perpetual calendar: seconds (0-59), minutes (0-59), hours (0-23).
// Three always blocks, each with asynchronous active-high reset (spec.md).
module calendar (
  input  wire       CLK,   // clock
  input  wire       RST,   // active-high asynchronous reset
  output reg  [5:0] Hours, // 0-23
  output reg  [5:0] Mins,  // 0-59
  output reg  [5:0] Secs   // 0-59
);

  // Seconds: count 0..59 and wrap.
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Secs <= 6'd0;
    else if (Secs == 6'd59)
      Secs <= 6'd0;
    else
      Secs <= Secs + 6'd1;
  end

  // Minutes: advance when seconds roll over from 59; wrap at 59.
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Mins <= 6'd0;
    else if (Secs == 6'd59) begin
      if (Mins == 6'd59)
        Mins <= 6'd0;
      else
        Mins <= Mins + 6'd1;
    end
  end

  // Hours: advance when minutes and seconds are both 59; wrap at 23.
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Hours <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59) begin
      if (Hours == 6'd23)
        Hours <= 6'd0;
      else
        Hours <= Hours + 6'd1;
    end
  end

endmodule
