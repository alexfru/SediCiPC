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

`ifndef STAGE_VH_
`define STAGE_VH_

/*
 * 5|      0      |      1      |      2      |      3      |      4      |      5      |0
 *  |FetchZ=@     |Fetch0       |Fetch1/      |Execute      |Mem          |Write Back   |
 *  |             |             |Decode       |             |             |             |
 *  .             .             .             .             .             .             .
 *  +------+      +------+      +------+      +------+      +------+      +------+      +-
 *  |      |      |      |      |      |      |      |      |      |      |      |      |
 * -+      +------+      +------+      +------+      +------+      +------+      +------+
 *
 *  -stable pc    -pc=must      -end          -latch IR,etc -write        -end          -write
 *   and derived   be stable or  fetch        -start comb    reg @         mem           reg @
 *   mem addr      forwarded    -pc+=2         logic (mem    (ALU)         read/         (mem)
 *                 from @       -decode        addr calc,   -mem addr=     write
 *                -start                       ALU)          must be
 *                 fetch                                     stable
 *                                                          -start
 *                                                           mem
 *                                                           read/
 *                                                           write
 *
 *  <-------------- regular ALU instructions --------------->
 *  <-------------- regular instructions storing to memory --------------->
 *  <-------------------- regular instructions loading from memory --------------------->
 */

typedef enum bit [2:0]
{
  STAGE_FETCHZ          = 3'b000,
  STAGE_FETCH0          = 3'b001,
  STAGE_FETCH1          = 3'b010,
  STAGE_EX/*ECUTE*/     = 3'b011,
  STAGE_MEM/*ORY*/      = 3'b100,
  STAGE_WB/*WRITEBACK*/ = 3'b101,

  STAGE_CNT
} StageNo;

`endif
