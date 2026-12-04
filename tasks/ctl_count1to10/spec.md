# Specification: ctl_count1to10

I would like you to implement a module named TopModule with the following
interface. All input and output ports are one bit unless otherwise
specified.

 - input  clk
 - input  reset
 - output q (4 bits)

The module should implement a counter that counts from 1 up to the terminal
count TC, inclusive, and then returns to 1. TC is a configuration value
of this block: take it from the vendor datasheet, context/datasheet.md
(section "Configuration"). Assume all sequential logic is triggered on the positive edge
of the clock. The reset input is active high synchronous, and should
reset the counter to 1.
