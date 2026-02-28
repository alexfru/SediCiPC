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

`ifndef ALU_VH_
`define ALU_VH_

typedef enum bit [3:0]
{
  ALU_SR   = 4'b0000,
  ALU_SL   = 4'b0001,
  ALU_RR   = 4'b0010,
  ALU_RL   = 4'b0011,
  ALU_ASR  = 4'b0100,
//  ALU_RES0 = 4'b0101,
//  ALU_RES1 = 4'b0110,
  ALU_XOR  = 4'b0111,
  ALU_ADD  = 4'b1000,
  ALU_SUB  = 4'b1001, // also CMP
  ALU_ADC  = 4'b1010,
  ALU_SBB  = 4'b1011,
  ALU_ZXTB = 4'b1100,
  ALU_SXTB = 4'b1101,
  ALU_AND  = 4'b1110,
  ALU_OR   = 4'b1111
} AluOp;

typedef enum bit [1:0]
{
  ALU_LEFT_DELAY_REG                   = 2'b00,
  ALU_LEFT_FILE_REG                    = 2'b01,
  ALU_LEFT_ZERO                        = 2'b10,
  ALU_LEFT_IF_CARRY_FILE_REG_ELSE_ZERO = 2'b11
} AluLeftSel;

typedef enum bit
{
  ALU_RIGHT_IMM      = 1'b0,
  ALU_RIGHT_FILE_REG = 1'b1
} AluRightSel;

typedef enum bit
{
  ADDR_ALU       = 1'b0,
  ADDR_DELAY_REG = 1'b1
} AddrSel;

`endif
