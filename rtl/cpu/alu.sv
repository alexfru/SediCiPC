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
 * ALU.
 */

`include "alu.vh"

module Alu
#(
  parameter WIDTH = 16
)
(
  input [WIDTH-1:0] l,
  input [WIDTH-1:0] r,
  input carry_in,

  input [3:0] op,

  input oe,
  output tri [WIDTH-1:0] eo,
  output logic [WIDTH-1:0] o,

  output logic carry_out,
  output       zero_out,
  output       sign_out,
  output logic signed_overflow_out
);

  localparam SHIFT_COUNT_WIDTH = $clog2(WIDTH);
  localparam EXTENSION_WIDTH = WIDTH - 8;

  logic [SHIFT_COUNT_WIDTH-1:0] shift_count;

  logic temp_carry_out, temp;

  always_comb begin
    shift_count = r[SHIFT_COUNT_WIDTH-1:0];

    carry_out = '0;
    signed_overflow_out = '0;

    temp_carry_out = '0;
    temp = '0;

    case (op)
      ALU_SR: o = l >> shift_count;
      ALU_SL: o = l << shift_count;
      ALU_RR: o = (l << -shift_count) | (l >> shift_count);
      ALU_RL: o = (l << shift_count) | (l >> -shift_count);
      ALU_ASR: o = $signed(l) >>> shift_count; // N.B. LHS operand of >>> must be signed
      ALU_XOR: o = l ^ r;
      ALU_ADD: {temp_carry_out, o} = l + r;
      ALU_SUB: {temp_carry_out, o} = l - r; // also CMP
      ALU_ADC: {temp_carry_out, o, temp} = {l, carry_in} + {r, carry_in};
      ALU_SBB: {temp_carry_out, o, temp} = {l, 1'b0} - {r, carry_in};
      ALU_ZXTB: o = {{EXTENSION_WIDTH{1'b0}}, l[7:0]};
      ALU_SXTB: o = {{EXTENSION_WIDTH{l[7]}}, l[7:0]};
      ALU_AND: o = l & r;
      ALU_OR: o = l | r;
      default: o = '0;
    endcase

    case (op)
      ALU_ADD,
      ALU_SUB,
      ALU_ADC,
      ALU_SBB: begin
        // Signed overflow = carry-out of MSB ^ carry-in to MSB.
        signed_overflow_out =
          temp_carry_out ^ o[WIDTH-1] ^ l[WIDTH-1] ^ r[WIDTH-1];
        carry_out = temp_carry_out;
      end
    endcase
  end

  assign eo = oe ? o : {WIDTH{1'bz}};
  assign zero_out = (o == '0);
  assign sign_out = o[WIDTH-1];

endmodule
