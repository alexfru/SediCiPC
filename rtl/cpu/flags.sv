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
 * Flags register.
 */

module Flags
#(
  parameter WIDTH = 16,
            ARITHM_FLAGS_CNT = /*C,Z,S,O*/4,
            IRQ_CNT = (WIDTH - ARITHM_FLAGS_CNT) / 2
)
(
  input clk,
  input sel_input_iodata,
  input we,
  input oe,

  input carry_in,
  input zero_in,
  input sign_in,
  input signed_overflow_in,

  inout [WIDTH-1:0] iodata,

  output carry_out,
  output zero_out,
  output sign_out,
  output signed_overflow_out,

  input [IRQ_CNT-1:0] irq_o,
  output [IRQ_CNT-1:0] neg_irq_clr,
  output [IRQ_CNT-1:0] irq_mask
);

  logic [WIDTH-1:0] r;

  always_ff @(posedge clk)
    if (we)
      r <= sel_input_iodata ? iodata
                            : {r[WIDTH-1:ARITHM_FLAGS_CNT],
                               signed_overflow_in, sign_in, zero_in, carry_in};

  assign {signed_overflow_out, sign_out, zero_out, carry_out} =
    r[ARITHM_FLAGS_CNT-1:0];

  assign iodata = (oe & !we)
    ? {r[WIDTH-1:WIDTH-IRQ_CNT], irq_o[IRQ_CNT-1:0], r[ARITHM_FLAGS_CNT-1:0]}
    : {WIDTH{1'bz}};

  assign neg_irq_clr[IRQ_CNT-1:0] =
    r[IRQ_CNT-1+ARITHM_FLAGS_CNT:ARITHM_FLAGS_CNT];

  assign irq_mask[IRQ_CNT-1:0] = r[WIDTH-1:WIDTH-IRQ_CNT];

endmodule
