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
 * Debouncer (for buttons and such).
 */

module Debouncer
(
  input clkin,
  input buttin,
  output logic buttout
);

  logic meta, safe;
  logic [15:0] cnt;

  always_ff @(posedge clkin) begin
    /*
     * Synchronize the button input (buttin) to the clock (clkin)
     * by feeding it through two flip-flops.
     */
    meta <= buttin;
    safe <= meta;
    /*
     * Debounce the synchronized input (safe) by finding
     * a transition to a stable state.
     */
    if (safe == buttout) begin
      /*
       * Reset the counter if either nothing is happening
       * or the button was pressed and has since bounced back.
       */
      cnt <= '0;
    end else begin
      /*
       * Count for how long the button state has been stable
       * after its last change.
       */
      cnt <= cnt + 1'b1;
      /*
       * If it's been long enough, commit the change to the
       * debounced output (buttout).
       */
      if (cnt == 16'hFFFF)
        buttout <= ~buttout;
    end
  end

endmodule

module MultiDebouncer
#(
  parameter BUTTON_CNT = 1
)
(
  input clk,
  input rst,
  input [BUTTON_CNT-1:0] button_in,
  output logic [BUTTON_CNT-1:0] button_out,
  output logic irq // raised whenever a button is pressed or released
);

  // TBD!!! Revisit clock domain crossing and possibly fix/improve this.
  logic [BUTTON_CNT-1:0] meta, safe, last;
  logic [15:0] cnt;

  always_ff @(posedge clk or posedge rst)
    if (rst) begin
      meta <= '0;
      safe <= '0;
      last <= '0;
      button_out <= '0;
      cnt <= '0;
      irq <= '0;
    end else begin
      /*
       * Synchronize the button input (button_in) to the clock (clk)
       * by feeding it through two flip-flops.
       */
      meta <= button_in;
      safe <= meta;
      last <= safe;
      /*
       * Debounce the synchronized input (safe) by finding
       * a transition to a stable state.
       */
      cnt <= (last == safe) ? cnt + 1'b1 : '0;
      if (cnt == 16'hFFFF) begin
        button_out <= last;
        irq <= (button_out != last);
      end else begin
        irq <= '0;
      end
    end

endmodule
