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
 * Decoder of instruction immediates.
 */

`include "immdecoder.vh"

function CondVal
(
  input [3:0] cond,

  input flags_carry,
  input flags_zero,
  input flags_sign,
  input flags_signed_overflow
);

  case (cond)
    COND_C_LU:   return flags_carry;
    COND_Z_E:    return flags_zero;
    COND_S:      return flags_sign;
    COND_LEU:    return flags_carry | flags_zero;
    COND_L:      return flags_sign ^ flags_signed_overflow;
    COND_LE:     return (flags_sign ^ flags_signed_overflow) | flags_zero;
    COND_O:      return flags_signed_overflow;
    COND_NO:     return !flags_signed_overflow;
    COND_NC_GEU: return !flags_carry;
    COND_NZ_NE:  return !flags_zero;
    COND_NS:     return !flags_sign;
    COND_GU:     return !(flags_carry | flags_zero);
    COND_GE:     return !(flags_sign ^ flags_signed_overflow);
    COND_G:      return !((flags_sign ^ flags_signed_overflow) | flags_zero);
    default:     return '0;
  endcase

endfunction

module ImmDecoder
#(
  parameter WIDTH = 16
)
(
  input [WIDTH-1:0] instr,
  input [2:0] sel,

  input flags_carry,
  input flags_zero,
  input flags_sign,
  input flags_signed_overflow,

  output logic [WIDTH-1:0] imm
);

  logic [3:0] cond;
  logic cond_val;

  always_comb begin
    cond = instr[3:0];
    cond_val = CondVal(cond,
                       flags_carry, flags_zero, flags_sign,
                       flags_signed_overflow);

    case (sel)
      IMM_NEG1:        imm = WIDTH'(-1);
      IMM_UINT7:       imm = {{(WIDTH-7){1'b0}}, instr[6:0]};
      IMM_SINT7:       imm = {{(WIDTH-7){instr[6]}}, instr[6:0]};
      IMM_COND:        imm = cond_val
                             ? {{(WIDTH-8){instr[12]}}, instr[12:6], 1'b0}
                             : '0; // mini's jcc's simm7 location
      IMM_UPPER_SINT9: imm = {instr[9:1], {(WIDTH-9){1'b0}}}; // mini's imm9 location
      IMM_SINT9:       imm = {{(WIDTH-9){instr[9]}}, instr[9:1]}; // mini's imm9 location
      IMM_DBL_SINT11:  imm = {{(WIDTH-11-1){instr[10]}}, instr[10:0], 1'b0};
      IMM_NEG2:        imm = WIDTH'(-2);
      default:         imm = '0;
    endcase
  end

endmodule
