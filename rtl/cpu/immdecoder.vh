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

`ifndef IMM_DECODER_VH_
`define IMM_DECODER_VH_

typedef enum bit [3:0]
{
  COND_C_LU   = 'b0000,
  COND_Z_E    = 'b0001,
  COND_S      = 'b0010,
  COND_LEU    = 'b0011,
  COND_L      = 'b0100,
  COND_LE     = 'b0101,
  COND_O      = 'b0110,
  COND_NO     = 'b0111,
  COND_NC_GEU = 'b1000,
  COND_NZ_NE  = 'b1001,
  COND_NS     = 'b1010,
  COND_GU     = 'b1011,
  COND_GE     = 'b1100,
  COND_G      = 'b1101
} Cond;

typedef enum bit [2:0]
{
  IMM_NEG1        = 'b000,
  IMM_UINT7       = 'b001,
  IMM_SINT7       = 'b010,
  IMM_COND        = 'b011,
  IMM_UPPER_SINT9 = 'b100,
  IMM_SINT9       = 'b101,
  IMM_DBL_SINT11  = 'b110,
  IMM_NEG2        = 'b111 
} ImmSel;

`endif
