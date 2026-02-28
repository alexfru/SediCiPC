/*
Copyright (c) 2025-2026, Alexey Frunze
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.
2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
*/

/*
 * SediCi PC.
 *
 * Buttons.
 */

module Buttons
#(
  parameter BASE_ADDR,
            BUTTON_CNT = 1
)
(
  input clk,
  input rst,
  input [BUTTON_CNT-1:0] button_in,

  /*
   * addr=BASE_ADDR+0: r, buttons' state
   */
  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we,

  output irq // raised whenever a button is pressed or released
);

  wire [BUTTON_CNT-1:0] button_out;
  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  MultiDebouncer #(.BUTTON_CNT(BUTTON_CNT)) mdb
  (
    .clk(clk),
    .rst(rst),
    .button_in(button_in),
    .button_out(button_out),
    .irq(irq)
  );

  assign iodata = (cs & oe) ? 16'(button_out) : 16'bz;

endmodule
