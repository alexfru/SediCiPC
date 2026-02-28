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
 * SediCiPU and SediCi PC.
 *
 * ROM test.
 */

`ifndef UNDEFINED
  // Test writing to RAM (stack)...
  `addi(SP, SP, -2),
  `li16(R0, 'h1234), `sw(R0, SP, 0),
  `lw(R1, SP, 0), `expect_r16(R1, 'h1234),
  `li16(R0, 'hEDCB), `sw(R0, SP, 0),
  `lw(R1, SP, 0), `expect_r16(R1, 'hEDCB),
  `addi(SP, SP, 2),

  `TEST_PASSED(),
`endif

// TBD: unhardcode expected sp value.
`ifndef UNDEFINED
  // Test push/pop...
  `mov(R0, SP),
  `expect_r16(R0, 'h4000),
  `pushi(-64),
  `pushi(63),
  `mov(R0, SP),
  `expect_r16(R0, 'h4000 - 2 * 2),
  `lw(R0, SP, 0), `expect_r16(R0, 'h003F),
  `lw(R0, SP, 2), `expect_r16(R0, 'hFFC0),
  `pop(R0), // 003F
  `pop(R1), // FFC0
  `expect_r16(R0, 'h003F),
  `expect_r16(R1, 'hFFC0),
  `mov(R0, SP),
  `expect_r16(R0, 'h4000),

  `li16(R0, 'h1111),
  `li16(R1, 'h3333),
  `li16(R2, 'h5555),
  `li16(R3, 'h7777),
  `li16(R4, 'h9999),
  `li16(R5, 'hBBBB),
  `push(R0),
  `push(R1),
  `push(R2),
  `push(R3),
  `push(R4),
  `push(R5),
  `mov(R0, SP),
  `expect_r16(R0, 'h4000 - 6 * 2),
  `lw(R1, SP, 0), `expect_r16(R1, 'hBBBB),
  `lw(R1, SP, 5 * 2), `expect_r16(R1, 'h1111),
  `pop(R0),
  `pop(R1),
  `pop(R2),
  `pop(R3),
  `pop(R4),
  `pop(R5),
  `expect_r16(R0, 'hBBBB),
  `expect_r16(R1, 'h9999),
  `expect_r16(R2, 'h7777),
  `expect_r16(R3, 'h5555),
  `expect_r16(R4, 'h3333),
  `expect_r16(R5, 'h1111),
  `mov(R0, SP),
  `expect_r16(R0, 'h4000),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test swi/reti and the interrupt enable flag...
  // N.B. This test will clear and mask all IRQs, but there should be no
  // important IRQs upon reset.
  `li(R2, 0), `mf2(),
  `swi(2), `andi(R0, 1), `expect_z(),  // disabled initially
  `swi(3), `andi(R0, 1), `expect_z(),  // disabled after swi(2)
  `swi(2), `andi(R0, 1), `expect_nz(), // enabled after swi(3)
  `swi(3), `andi(R0, 1), `expect_z(),  // disabled after swi(2)
  `swi(2), `andi(R0, 1), `expect_nz(), // enabled after swi(3)
  `ei(), `swi(3), `andi(R0, 1), `expect_nz(),  // enabled after ei
  `di(), `swi(2), `andi(R0, 1), `expect_z(),  // disabled after di

  `TEST_PASSED(),
`endif
