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
 * LEDs.
 */

`include "defs.vh"

module Leds
#(
  parameter BASE_ADDR,
            LED_CNT = 6,
            INVERT = 1
)
(
  input clk,
  input rst,

  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we,

  output [LED_CNT-1:0] leds_out
);

  if (LED_CNT < 1 || LED_CNT > 16) begin
    `ERROR("Unexpected LED_CNT");
  end else begin
    logic [LED_CNT-1:0] state;

    wire cs = (addr[15:8] == BASE_ADDR[15:8]);

    always_ff @(posedge clk or posedge rst)
      if (rst)
        state <= '0;
      else if (cs && we && addr[7:0] == `LEDS_REG_STATE)
        state <= iodata[LED_CNT-1:0];

    assign iodata = (cs && oe && addr[7:0] == `LEDS_REG_STATE)
                    ? 16'(state)
                    : {16{1'bz}};

    if (INVERT) begin
      assign leds_out = ~state;
    end else begin
      assign leds_out = state;
    end
  end

endmodule
