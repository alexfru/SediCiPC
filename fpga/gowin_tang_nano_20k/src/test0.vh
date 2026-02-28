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
  // Test loading constants, arithmetic flags, comparison and conditional jumps.
  // Comparison and the conditional jumps are the foundation of tests and business logic.
  // N.B. This test will clear and mask all IRQs, but there should be no
  // important IRQs upon reset.
  `li(R2,  0), `mf2(), `expect_no(), `expect_ns(), `expect_nz(), `expect_nc(), `expect_gu(), `expect_ge(), `expect_g(),
  `li(R2,  1), `mf2(), `expect_no(), `expect_ns(), `expect_nz(), `expect_c(), `expect_leu(), `expect_ge(), `expect_g(),
  `li(R2,  2), `mf2(), `expect_no(), `expect_ns(), `expect_z(), `expect_nc(), `expect_leu(), `expect_ge(), `expect_le(),
  `li(R2,  3), `mf2(), `expect_no(), `expect_ns(), `expect_z(), `expect_c(), `expect_leu(), `expect_ge(), `expect_le(),
  `li(R2,  4), `mf2(), `expect_no(), `expect_s(), `expect_nz(), `expect_nc(), `expect_gu(), `expect_l(), `expect_le(),
  `li(R2,  5), `mf2(), `expect_no(), `expect_s(), `expect_nz(), `expect_c(), `expect_leu(), `expect_l(), `expect_le(),
  `li(R2,  6), `mf2(), `expect_no(), `expect_s(), `expect_z(), `expect_nc(), `expect_leu(), `expect_l(), `expect_le(),
  `li(R2,  7), `mf2(), `expect_no(), `expect_s(), `expect_z(), `expect_c(), `expect_leu(), `expect_l(), `expect_le(),
  `li(R2,  8), `mf2(), `expect_o(), `expect_ns(), `expect_nz(), `expect_nc(), `expect_gu(), `expect_l(), `expect_le(),
  `li(R2,  9), `mf2(), `expect_o(), `expect_ns(), `expect_nz(), `expect_c(), `expect_leu(), `expect_l(), `expect_le(),
  `li(R2, 10), `mf2(), `expect_o(), `expect_ns(), `expect_z(), `expect_nc(), `expect_leu(), `expect_l(), `expect_le(),
  `li(R2, 11), `mf2(), `expect_o(), `expect_ns(), `expect_z(), `expect_c(), `expect_leu(), `expect_l(), `expect_le(),
  `li(R2, 12), `mf2(), `expect_o(), `expect_s(), `expect_nz(), `expect_nc(), `expect_gu(), `expect_ge(), `expect_g(),
  `li(R2, 13), `mf2(), `expect_o(), `expect_s(), `expect_nz(), `expect_c(), `expect_leu(), `expect_ge(), `expect_g(),
  `li(R2, 14), `mf2(), `expect_o(), `expect_s(), `expect_z(), `expect_nc(), `expect_leu(), `expect_ge(), `expect_le(),
  `li(R2, 15), `mf2(), `expect_o(), `expect_s(), `expect_z(), `expect_c(), `expect_leu(), `expect_ge(), `expect_le(),
  // Also test clc and stc...
  `clc(), `expect_nc(),
  `stc(), `expect_c(),
  // And cmp for equality/inequality as well...
  `li(R1, 3),
  `li(R2, 33),
  `cmp(R1, R1), `expect_e(),
  `cmp(R2, R2), `expect_e(),
  `cmp(R1, R2), `expect_ne(),
  `cmp(R2, R1), `expect_ne(),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test loading and adding constants...
  // Start with just li and addi...
  `li(R0, -64), `addi(R0, R0, +63), `addi(R0, R0, +1), `expect_z(),
  `li(R1, -63), `addi(R1, R1, +63), `expect_z(),
  `li(R2,  -1), `addi(R2, R2,  +1), `expect_z(),
  `li(R3,  +0), `addi(R3, R3,  +0), `expect_z(),
  `li(R4,  +1), `addi(R4, R4,  -1), `expect_z(),
  `li(R5, +63), `addi(R5, R5, -63), `expect_z(),

  // Now also use addu...
  `li(R0, 'h000), `expect_r16(R0, 'h0000),
  `li(R1, 'h011), `expect_r16(R1, 'h0011),
  `li(R2, 'h022), `expect_r16(R2, 'h0022),
  `li(R3, 'h133), `expect_r16(R3, 'hFF33),
  `li(R4, 'h144), `expect_r16(R4, 'hFF44),
  `li(R5, 'h155), `expect_r16(R5, 'hFF55),

  `li16(R0, 'hEEEE), `expect_r16(R0, 'hEEEE),
  `li16(R1, 'hCCCC), `expect_r16(R1, 'hCCCC),
  `li16(R2, 'hAAAA), `expect_r16(R2, 'hAAAA),
  `li16(R3, 'h8888), `expect_r16(R3, 'h8888),
  `li16(R4, 'h6666), `expect_r16(R4, 'h6666),
  `li16(R5, 'h4444), `expect_r16(R5, 'h4444),

  `li16(R0, 'h1111), `expect_r16(R0, 'h1111),
  `li16(R1, 'h3333), `expect_r16(R1, 'h3333),
  `li16(R2, 'h5555), `expect_r16(R2, 'h5555),
  `li16(R3, 'h7777), `expect_r16(R3, 'h7777),
  `li16(R4, 'h9999), `expect_r16(R4, 'h9999),
  `li16(R5, 'hBBBB), `expect_r16(R5, 'hBBBB),

  // Now also use lurpc...
  `lurpc(R0, 'h123),
  `addi(R1, PC, -2), `addu(R1, 'h123),
  `cmp(R0, R1), `expect_e(),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test mov...
  `li16(R0, 'h1111),
  `li16(R1, 'h3333),
  `li16(R2, 'h5555),
  `li16(R3, 'h7777),
  `li16(R4, 'h9999),
  `li16(R5, 'hBBBB),
  `mov(R0, R1), `expect_r16(R0, 'h3333),
  `mov(R5, R0), `expect_r16(R5, 'h3333),
  `mov(R1, R4), `expect_r16(R1, 'h9999),
  `mov(R2, R3), `expect_r16(R2, 'h7777),
  `mov(R3, R4), `expect_r16(R3, 'h9999),
  `mov(R4, R0), `expect_r16(R4, 'h3333),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Some more tests for conditional jumps...
  `li(R0, 17),
  `clc(),
  `jnc(2),
  `addi(R0, R0, 1),
  `addi(R0, R0, 2),
  `addi(R0, R0, 4),
  `expect_r16(R0, 21),

  `stc(),
  `jnc(2),
  `addi(R0, R0, 1),
  `addi(R0, R0, 2),
  `addi(R0, R0, 4),
  `expect_r16(R0, 28),

  `clc(),
  `jc(2),
  `addi(R0, R0, 1),
  `addi(R0, R0, 2),
  `addi(R0, R0, 4),
  `expect_r16(R0, 35),

  `stc(),
  `jc(2),
  `addi(R0, R0, 1),
  `addi(R0, R0, 2),
  `addi(R0, R0, 4),
  `expect_r16(R0, 39),

  `stc(),
  `jc(2),
  `addi(R0, R0, 8),
  `clc(),
  `jc(-3),
  `expect_r16(R0, 47),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test j, nop...
  `li(R0, 42),
  `j(2),
  `addi(R0, R0, 1),
  `addi(R0, R0, 2),
  `addi(R0, R0, 4),
  `expect_r16(R0, 46),

  `addi(R0, R0, 8),
  `nop(),
  `expect_r16(R0, 54),

  `j(2),
  `addi(R0, R0, 16),
  `j(1),
  `j(-3),
  `expect_r16(R0, 70),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test mrs/msr...
  // Offsets from 0 to 16KB-1 must map first 16 KB of 4 MB upon reset,
  // check the selectors for zero...
  `li(R1, -1), `li(R4, 0), `mrs(R1, R4), `expect_r16(R1, 0), // program/code selector
  `li(R2, -1), `li(R3, 4), `mrs(R2, R3), `expect_r16(R2, 0), // data selector

  // Just write and read back other selectors...
  `li(R1, 'h55), `li(R2, 1), `msr(R2, R1), `mrs(R3, R2), `expect_r16(R3, 'h55),
  `li(R3, 'hAA), `li(R4, 2), `msr(R4, R3), `mrs(R5, R4), `expect_r16(R5, 'hAA),
  `li(R5, 'hC3), `li(R0, 3), `msr(R0, R5), `mrs(R1, R0), `expect_r16(R1, 'hC3),
  `li(R1, 'h3C), `li(R0, 5), `msr(R0, R1), `mrs(R5, R0), `expect_r16(R5, 'h3C),
  `li(R3, 'hF0), `li(R2, 6), `msr(R2, R3), `mrs(R1, R2), `expect_r16(R1, 'hF0),
  `li(R5, 'h0F), `li(R4, 7), `msr(R4, R5), `mrs(R3, R4), `expect_r16(R3, 'h0F),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test jal...
  `li(R0, 42),
  `addi(R3, PC, 2),   // R3 points to first skipped addi()
  `jal(2),            // R5 points to first skipped addi()
  `addi(R0, R0, 1),   // skipped
  `addi(R0, R0, 2),   // skipped
  `addi(R0, R0, 4),   // executed
  `expect_r16(R0, 46),
  `cmp(R5, R3),
  `expect_e(),

  `addi(R3, PC, 12),  // R3 points to expect_r16()
  `jal(4),
  `addi(R0, R0, 16),
  `cmp(R5, R3),
  `expect_e(),
  `jal(1),
  `jal(-5),           // R5 points to expect_r16()
  `expect_r16(R0, 62),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test basic ALU operations (reg & imm)...
  `li(R1, -1),
  `li(R2, 'hAA),
  `li16(R3, 'h7C33),
  `mov(R4, R3),

  `andi(R1, 'h55), `expect_nz(), `expect_r16(R1, 'h0055),
  `andi(R2, 'h55), `expect_z(),  `expect_r16(R2, 'h0000),
  `ori(R3, 'h45),  `expect_nz(), `expect_r16(R3, 'h7C77),
  `xori(R4, 'h7A), `expect_nz(), `expect_r16(R4, 'h7C49),

  `TEST_PASSED(),
`endif
