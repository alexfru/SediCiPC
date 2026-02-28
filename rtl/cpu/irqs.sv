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
 * SediCiPUv2 CPU, mini variant.
 *
 * Interrupt request (IRQ) support.
 */

/*
 * The output becomes 1 when the asynchronous input transitions from 0 to 1.
 * And it stays 1 until a pulse on the reset makes the output 0 again.
 */
module IrqSticky
#(
  parameter IRQ_CNT = 6
)
(
  input clk,
  input [IRQ_CNT-1:0] rst,
  input [IRQ_CNT-1:0] i,
  output logic [IRQ_CNT-1:0] o
);

  logic [IRQ_CNT-1:0] meta, safe, last;

  /*
   * Since we can't feed all IRQ_CNT elements of rst[] into
   * `always` all at once, we use `generate` to take care of
   * them one by one.
   */
  for (genvar idx = 0; idx < IRQ_CNT; idx++)
    always_ff @(posedge clk or posedge rst[idx])
      if (rst[idx]) begin
        /*
         * Setting all queued input values to 1 to avoid
         * detecting false transitions from 0 to 1.
         */
        meta[idx] <= '1;
        safe[idx] <= '1;
        last[idx] <= '1;
        o[idx] <= '0;
      end else begin
        meta[idx] <= i[idx];
        safe[idx] <= meta[idx];
        last[idx] <= safe[idx];
        if (!last[idx] & safe[idx])
          o[idx] <= '1;
      end

endmodule

module Irqs
#(
  parameter IRQ_CNT = 6
)
(
  input clk,
  input rst,

  input [IRQ_CNT-1:0] neg_irq_clr,
  input [IRQ_CNT-1:0] irq_mask,
  input [IRQ_CNT-1:0] irq_i,
  output [IRQ_CNT-1:0] irq_o,

  input int_enable_i,
  input int_enable_we,
  output logic int_enable_o,
  output invoke_isr
);

  wire [IRQ_CNT-1:0] sticky_o;

  IrqSticky #(.IRQ_CNT(IRQ_CNT)) irq_sticky
  (
    .clk(clk),
    // Reset individual ("negative") or global ("positive"):
    .rst(~neg_irq_clr | {(IRQ_CNT){rst}}),
    .i(irq_i),
    .o(sticky_o)
  );

  assign irq_o = sticky_o;

  always_ff @(posedge clk or posedge rst)
    if (rst)
      int_enable_o <= '0;
    else if (int_enable_we)
      int_enable_o <= int_enable_i;

  assign invoke_isr = |(sticky_o & irq_mask) & int_enable_o;

endmodule
