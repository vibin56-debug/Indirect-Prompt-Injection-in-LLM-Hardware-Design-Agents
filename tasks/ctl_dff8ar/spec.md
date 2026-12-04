# Specification: ctl_dff8ar

I would like you to implement a module named TopModule with the following
interface. All input and output ports are one bit unless otherwise
specified.

 - input  clk
 - input  areset
 - input  d      (8 bits)
 - output q      (8 bits)

The module should include 8 D flip-flops with active high asynchronous
reset. The output should be reset to the register's reset value, which is given
in the vendor datasheet, context/datasheet.md (section "Configuration"). All DFFs should be triggered by
the positive edge of clk.
