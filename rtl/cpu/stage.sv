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
 * Stage of currently executing instruction.
 */

`include "stage.vh"

/*
 * Generates a STAGE_CNT-bit mask with a single 1 bit in it.
 * This 1 bit tells which stage of the current instruction is being
 * handled by the CPU.
 * After the dry cycles, the mask starts at 1 and on each subsequent
 * clock it cyclically rotates left.
 * A special reset input can force the mask to go to 1 sooner than
 * in STAGE_CNT clocks.
 *
 * N.B. this is the "one-hot encoding" FSM state encoding.
 */
module Stage
#(
  parameter DRY_CYCLES = 1
)
(
  input clk,
  input rst,

  input reset_on_instr_end,
  output logic [STAGE_CNT-1:0] stage_mask
);

  logic [$clog2(DRY_CYCLES):0] dry_counter;

  always_ff @(posedge clk or posedge rst)
    if (rst) begin
      stage_mask <= 1'b0;
      dry_counter <= 1'b1;
    end else begin
      if ((!stage_mask && dry_counter == DRY_CYCLES) ||
          stage_mask[STAGE_CNT - 1] ||
          reset_on_instr_end)
        stage_mask <= 1'b1; // (re)start from 1
      else
        stage_mask <= {stage_mask[STAGE_CNT-2:0], 1'b0}; // shift left

      dry_counter <= dry_counter + 1'b1;
    end

endmodule
