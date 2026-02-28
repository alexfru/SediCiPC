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

`define SPEEDUP_MULDIV

`ifndef UNDEFINED
  // Test unary operations...
  `li(R0, 'h7F),
  `li16(R1, 'h5555),
  `li16(R2, 'hFF7F),
  `mov(R3, R2),
  `li(R4, 'h80),
  `mov(R5, R4),
  `neg(R0), `expect_r16(R0, 'hFF81),
  `cpl(R1), `expect_r16(R1, 'hAAAA),
  `zxtb(R2), `expect_r16(R2, 'h007F),
  `sxtb(R3), `expect_r16(R3, 'h007F),
  `zxtb(R4), `expect_r16(R4, 'h0080),
  `sxtb(R5), `expect_r16(R5, 'hFF80),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test basic ALU operations (reg & reg)...
  `li16(R1, 'h3FFC),
  `li16(R0, 'hCFF3),
  `mov(R2, R0),
  `mov(R3, R0),
  `mov(R4, R0),
  `mov(R5, R0),
  `add(R0, R1), `expect_r16(R0, 'h0FEF),
  `sub(R2, R1), `expect_r16(R2, 'h8FF7),
  `and(R3, R1), `expect_r16(R3, 'h0FF0),
  `or(R4, R1),  `expect_r16(R4, 'hFFFF),
  `xor(R5, R1), `expect_r16(R5, 'hF00F),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test add/sub, adc/sbb, addi, adcz with different carry-ins...
  `li(R1, 1),
  `li(R2, 3),
  `mov(R3, R2),
  `mov(R4, R2),
  `mov(R5, R2),

  `stc(),
  `add(R2, R1), `expect_r16(R2, 'h0004),
  `clc(),
  `add(R2, R1), `expect_r16(R2, 'h0005),
  `stc(),
  `adc(R3, R1), `expect_r16(R3, 'h0005),
  `clc(),
  `adc(R3, R1), `expect_r16(R3, 'h0006),
  `stc(),
  `sub(R4, R1), `expect_r16(R4, 'h0002),
  `clc(),
  `sub(R4, R1), `expect_r16(R4, 'h0001),
  `stc(),
  `sbb(R5, R1), `expect_r16(R5, 'h0001),
  `clc(),
  `sbb(R5, R1), `expect_r16(R5, 'h0000),

  `li(R2, 3),
  `mov(R3, R2),
  `mov(R4, R2),
  `mov(R5, R2),

  `stc(),
  `addi(R2, R2, 1), `expect_r16(R2, 'h0004),
  `clc(),
  `addi(R2, R2, 1), `expect_r16(R2, 'h0005),

  `li(R1, 3),
  `mov(R2, R1),
  `stc(),
  `adcz(R1), `expect_r16(R1, 'h0004),
  `clc(),
  `adcz(R2), `expect_r16(R2, 'h0003),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test cmp and conditional jumps...
  `li(R1, -1),
  `li(R2, 0),
  `li(R3, 1),
  `cmp(R1, R1), `expect_e(),  `expect_le(), `expect_ge(), `expect_leu(), `expect_geu(),
  `cmp(R1, R2), `expect_ne(), `expect_l(),  `expect_le(), `expect_gu(),  `expect_geu(),
  `cmp(R1, R3), `expect_ne(), `expect_l(),  `expect_le(), `expect_gu(),  `expect_geu(),
  `cmp(R2, R1), `expect_ne(), `expect_g(),  `expect_ge(), `expect_lu(),  `expect_leu(),
  `cmp(R2, R2), `expect_e(),  `expect_le(), `expect_ge(), `expect_leu(), `expect_geu(),
  `cmp(R2, R3), `expect_ne(), `expect_l(),  `expect_le(), `expect_lu(),  `expect_leu(),
  `cmp(R3, R1), `expect_ne(), `expect_g(),  `expect_ge(), `expect_lu(),  `expect_leu(),
  `cmp(R3, R2), `expect_ne(), `expect_g(),  `expect_ge(), `expect_gu(),  `expect_geu(),
  `cmp(R3, R3), `expect_e(),  `expect_le(), `expect_ge(), `expect_leu(), `expect_geu(),

  `cmpi(R1, -1), `expect_e(),  `expect_le(), `expect_ge(), `expect_leu(), `expect_geu(),
  `cmpi(R1, +0), `expect_ne(), `expect_l(),  `expect_le(), `expect_gu(),  `expect_geu(),
  `cmpi(R1, +1), `expect_ne(), `expect_l(),  `expect_le(), `expect_gu(),  `expect_geu(),
  `cmpi(R2, -1), `expect_ne(), `expect_g(),  `expect_ge(), `expect_lu(),  `expect_leu(),
  `cmpi(R2, +0), `expect_e(),  `expect_le(), `expect_ge(), `expect_leu(), `expect_geu(),
  `cmpi(R2, +1), `expect_ne(), `expect_l(),  `expect_le(), `expect_lu(),  `expect_leu(),
  `cmpi(R3, -1), `expect_ne(), `expect_g(),  `expect_ge(), `expect_lu(),  `expect_leu(),
  `cmpi(R3, +0), `expect_ne(), `expect_g(),  `expect_ge(), `expect_gu(),  `expect_geu(),
  `cmpi(R3, +1), `expect_e(),  `expect_le(), `expect_ge(), `expect_leu(), `expect_geu(),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test shifts...
  `li(R0, -1),

  `li16(R1, 'h8765),
  `mov(R2, R1),

  `li(R3, 8),
  `rl(R1, R3), `expect_r16(R1, 'h6587),
  `rr(R2, R3), `expect_r16(R2, 'h6587),

  `li(R3, 4),
  `rl(R1, R3), `expect_r16(R1, 'h5876),
  `rr(R2, R3), `expect_r16(R2, 'h7658),

  `sl(R1, R3), `expect_r16(R1, 'h8760),
  `sr(R2, R3), `expect_r16(R2, 'h0765),

  `li16(R4, 'h8888),
  `mov(R5, R4),
  `li(R3, 1),
  `sl(R4, R3), `expect_r16(R4, 'h1110),
  `sr(R5, R3), `expect_r16(R5, 'h4444),

  `li(R3, 2),
  `sl(R4, R3), `expect_r16(R4, 'h4440),
  `sr(R5, R3), `expect_r16(R5, 'h1111),

  `li16(R1, 'h8765),
  `mov(R2, R1),
  `li(R3, 4),
  `asr(R1, R3), `expect_r16(R1, 'hF876),
  `sr(R2, R3),  `expect_r16(R2, 'h0876),
  `li(R3, 8),
  `asr(R1, R3), `expect_r16(R1, 'hFFF8),
  `sr(R2, R3),  `expect_r16(R2, 'h0008),
  `li(R3, 2),
  `asr(R1, R3), `expect_r16(R1, 'hFFFE),
  `sr(R2, R3),  `expect_r16(R2, 'h0002),
  `li(R3, 1),
  `asr(R1, R3), `expect_r16(R1, 'hFFFF),
  `sr(R2, R3),  `expect_r16(R2, 'h0001),

  `li16(R1, 'h8765),
  `mov(R2, R1),
  `mov(R3, R1),
  `mov(R4, R1),
  `rli(R1, 4),  `expect_r16(R1, 'h7658),
  `sli(R2, 4),  `expect_r16(R2, 'h7650),
  `sri(R3, 4),  `expect_r16(R3, 'h0876),
  `asri(R4, 4), `expect_r16(R4, 'hF876),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test sac...
  `li(R1, 3),
  `li(R5, 5),
  `sac(R1, R5, 7), `expect_r16(R1, 'h0283),
  `li(R4, 7),
  `li(R2, 3),
  `sac(R4, R2, 5), `expect_r16(R4, 'h0067),
  `li(R0, 3),
  `sac(R0, R0, 5), `expect_r16(R0, 'h0063),
  `li(R3, 'h55),
  `sac(R3, R0, 8), `expect_r16(R3, 'h6355),
  `li(R2, 10),
  `li(R5, 9),
  `sac(R2, R5, 3),
  `sac(R2, R5, 1), `expect_r16(R2, 'h0064),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test `add r, r, simm7` with PC being one of the operands,
  // also test linking...
  `li(R5, 1),
  `addi(R1, PC, 2),   // R1 points to expect_e()
  `cmp(R1, PC),
  `expect_e(),
  `expect_r16(R5, 'h0001),

  `li(R2, 0),
  `addi(R1, PC, 0),   // R1 points to next addi()
  `addi(PC, R1, 4),   // jump to executed
  `addi(R2, R2, 1),   // skipped
  `addi(R2, R2, 2),   // executed
  `expect_r16(R2, 'h0002),
  `expect_r16(R5, 'h0001),

  `li(R2, 0),
  `addi(R1, PC, 0),     // R1 points to next addi()
  `addi(R3, PC, 2),     // R3 points to skipped addi()
  `addi(PC, R1, 6 + 1), // jump to executed and link to skipped
  `addi(R2, R2, 1),     // skipped
  `addi(R2, R2, 2),     // executed
  `expect_r16(R2, 'h0002),
  `cmp(R5, R3),
  `expect_e(),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Some more load/store tests...
  `addi(SP, SP, -2),
  `li(R0, -256),
  `sw(R0, SP, 0),
  `mov(R0, SP),
  `lb(R1, SP, 0), `expect_r16(R1, 'h0000),
  `lb(R2, R0, 1), `expect_r16(R2, 'h00FF),
  `sb(R1, SP, 1),
  `sb(R2, R0, 0),
  `lb(R1, SP, 0), `expect_r16(R1, 'h00FF),
  `lb(R2, R0, 1), `expect_r16(R2, 'h0000),
  `addi(SP, SP, 2),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test PC-relative addressing in loads and stores...
  `lb(R1, PC, -2), `expect_r16(R1, 'h00FE),
  `lb(R1, PC, -1), `expect_r16(R1, 'h0007),
  `lw(R1, PC, -2), `expect_r16(R1, 'h27FE),
  `sw(R1, PC, -2), // Encoded as 67FE; ROM shouldn't be writable
  `lw(R1, PC, -4), `expect_r16(R1, 'h67FE),
  `addi(R0, PC, 0),
  `lwp(R1, R0), `expect_r16(R1, 'hE461),
  `addi(R0, PC, 0),
  `swp(R1, R0), // Encoded as E465; ROM shouldn't be writable
  `lw(R1, PC, -4), `expect_r16(R1, 'hE465),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test addm/subm...
  `pushi16(2048), `pushi16(1024), `pushi16(512), `pushi16(256), `pushi(8), `pushi(4), `pushi(2), `pushi(1), `pushi(0),
  `addi(R1, SP, 8), // R1 points to 8
  `li(R2, 0),
  `addm(R2, R1, -8), `expect_z(),
  `addm(R2, R1, -6), `expect_nz(),
  `addm(R2, R1, -4), `expect_nz(),
  `addm(R2, R1, -2), `expect_nz(),
  `addm(R2, R1, 0), `expect_nz(),
  `addm(R2, R1, 2), `expect_nz(),
  `addm(R2, R1, 4), `expect_nz(),
  `addm(R2, R1, 6), `expect_nz(),
  `addm(R2, R1, 8), `expect_nz(),
  `expect_r16(R2, 'h0F0F),
  `addi(SP, SP, 18),

  // 0,6 0,1  1,0 1,2  2,1 2,3  3,2 3,4  4,3 4,5
  //   1   2    3   5    7  11   13  17   19  23
  `pushi(23), `pushi(19), `pushi(17), `pushi(13), `pushi(11), `pushi(7), `pushi(5), `pushi(3), `pushi(2), `pushi(1),

  `li(R0, -1),
  `addi(SP, SP, 0),
  `addm(R0, SP, 0),
  `addi(R1, SP, -2),
  `addm(R0, R1, 4),
  `expect_r16(R0, 2),
  `li(R1, -1),
  `addi(R0, SP, 6),
  `addm(R1, R0, -2),
  `addi(R2, SP, 0),
  `addm(R1, R2, 6),
  `expect_r16(R1, 7),
  `li(R2, -1),
  `addi(R1, SP, 8),
  `addm(R2, R1, 0),
  `addi(R3, SP, 9),
  `addm(R2, R3, 1),
  `expect_r16(R2, 17),
  `li(R3, -1),
  `addi(R2, SP, -4),
  `addm(R3, R2, 16),
  `addi(R4, SP, 7),
  `addm(R3, R4, 7),
  `expect_r16(R3, 29),
  `li(R4, -1),
  `addi(R3, SP, 1),
  `addm(R4, R3, 15),
  `addi(R5, SP, 20),
  `addm(R4, R5, -2),
  `expect_r16(R4, 41),

  `li(R0, 1),
  `addi(SP, SP, 0),
  `subm(R0, SP, 0),
  `addi(R1, SP, -2),
  `subm(R0, R1, 4),
  `expect_r16(R0, -2),
  `li(R1, 1),
  `addi(R0, SP, 6),
  `subm(R1, R0, -2),
  `addi(R2, SP, 0),
  `subm(R1, R2, 6),
  `expect_r16(R1, -7),
  `li(R2, 1),
  `addi(R1, SP, 8),
  `subm(R2, R1, 0),
  `addi(R3, SP, 9),
  `subm(R2, R3, 1),
  `expect_r16(R2, -17),
  `li(R3, 1),
  `addi(R2, SP, -4),
  `subm(R3, R2, 16),
  `addi(R4, SP, 7),
  `subm(R3, R4, 7),
  `expect_r16(R3, -29),
  `li(R4, 1),
  `addi(R3, SP, 1),
  `subm(R4, R3, 15),
  `addi(R5, SP, 20),
  `subm(R4, R5, -2),
  `expect_r16(R4, -41),

  `addi(SP, SP, 20),

  `TEST_PASSED(),
`endif

// N.B. C/C++ octals (0333) are treated as decimal here.
`ifndef UNDEFINED
  // Test subroutine prolog/epilog helpers...
  `li(R0, 0),
  `li(R1, 0),
  `li(R2, 222),
  `li(R3, 'o333),
  `mov(R4, SP),
  `pushi16('hBB11),
  `pushi16('hAA00),
  `jal(23),
  `expect_r16(R0, 'hAA00),
  `expect_r16(R1, 'hBB11),
  `expect_r16(R2, 222),
  `expect_r16(R3, 'o333),
  `cmp(R4, SP), `expect_e(),
  `j(16),
  `addi(SP, SP, -8),
  `sw(R2, SP, 6),
  `sw(R3, SP, 4),
  `ss5r(R4),
  `lw(R0, SP, 8),
  `lw(R1, SP, 10),
  `neg(R2),
  `neg(R3),
  `neg(R4),
  `neg(R5),
  `ls5r(R4),
  `lw(R3, SP, 4),
  `lw(R2, SP, 6),
  `last(12),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test writing to the Flags reg, focusing on the arithmetic flags...
  `li16(R2, `FLAGS_BASE + 0), // FLAGS_BASE to keep IRQs working
  `mov(R1, R2),
  `mf2(),
  `m2f(),
  `xor(R1, R2), `rli(R1, 6), `sli(R1, 6), `expect_z(), `expect_r16(R1, 0),
  `li16(R2, `FLAGS_BASE + 1),
  `mov(R1, R2),
  `mf2(),
  `m2f(),
  `xor(R1, R2), `rli(R1, 6), `sli(R1, 6), `expect_z(), `expect_r16(R1, 0),
  `li16(R2, `FLAGS_BASE + 2),
  `mov(R1, R2),
  `mf2(),
  `m2f(),
  `xor(R1, R2), `rli(R1, 6), `sli(R1, 6), `expect_z(), `expect_r16(R1, 0),
  `li16(R2, `FLAGS_BASE + 4),
  `mov(R1, R2),
  `mf2(),
  `m2f(),
  `xor(R1, R2), `rli(R1, 6), `sli(R1, 6), `expect_z(), `expect_r16(R1, 0),
  `li16(R2, `FLAGS_BASE + 8),
  `mov(R1, R2),
  `mf2(),
  `m2f(),
  `xor(R1, R2), `rli(R1, 6), `sli(R1, 6), `expect_z(), `expect_r16(R1, 0),
  `li16(R2, `FLAGS_BASE + 15),
  `mov(R1, R2),
  `mf2(),
  `m2f(),
  `xor(R1, R2), `rli(R1, 6), `sli(R1, 6), `expect_z(), `expect_r16(R1, 0),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test flags preservation in flag-preserving instructions:
  // + push/pop, lx/sx
  // + di/ei
  // + li, lurpc, mov, last
  // + zxt/sxt, cpl
  // + `add SP/PC, r, simm7`, `addu SP, imm9`
  // + j<cond>, j, jal
  // + mrs/msr
  // + swi/reti
  // + mf2/m2f
  `addi(SP, SP, -2 * 2),

  // FLAGS_BASE to keep IRQs working
  `li16(R2, `FLAGS_BASE), `mf2(), `push(R0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `pushi(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `pop(R0), `pop(R0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `lb(R0, SP, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `sb(R0, SP, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `lw(R0, SP, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `sw(R0, SP, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `li(R0, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `lurpc(R0, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `mov(R0, R1), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `addi(R5, PC, 4), `mf2(), `last(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `zxtb(R2), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `sxtb(R2), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `cpl(R2), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `addi(SP, SP, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `mov(R0, SP), `addi(SP, R0, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `addi(R5, PC, 4), `mf2(), `addi(PC, R5, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `addi(R5, PC, 4), `mf2(), `addi(PC, R5, 1), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `addu(SP, 0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jc(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jz(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `js(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jo(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jleu(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jl(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jle(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jnc(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jnz(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jns(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jno(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jgu(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jge(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jg(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `j(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `mf2(), `jal(0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `li(R0, 4), `mf2(), `mrs(R1, R0), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `li(R0, 4), `mf2(), `msr(R0, R1), `m2f(), `andi(R2, 15), `expect_z(),
  `li16(R2, `FLAGS_BASE), `addi(R5, PC, 6 + 1)/*ints enabled*/, `mf2(), `mov(R2, R5), `swi(7),
    `mov(R0, R2), `m2f(), `andi(R0, 15), `expect_z(), `andi(R2, 15), `expect_z(),

  // FLAGS_BASE to keep IRQs working
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `push(R0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `pushi(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `pop(R0), `pop(R0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `lb(R0, SP, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `sb(R0, SP, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `lw(R0, SP, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `sw(R0, SP, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `li(R0, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `lurpc(R0, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `mov(R0, R1), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `addi(R5, PC, 4), `mf2(), `last(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `zxtb(R2), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `sxtb(R2), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `cpl(R2), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `addi(SP, SP, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `mov(R0, SP), `addi(SP, R0, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `addi(R5, PC, 4), `mf2(), `addi(PC, R5, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `addi(R5, PC, 4), `mf2(), `addi(PC, R5, 1), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `addu(SP, 0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jc(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jz(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `js(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jo(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jleu(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jl(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jle(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jnc(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jnz(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jns(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jno(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jgu(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jge(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jg(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `j(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `mf2(), `jal(0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `li(R0, 4), `mf2(), `mrs(R1, R0), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `li(R0, 4), `mf2(), `msr(R0, R1), `m2f(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),
  `li16(R2, `FLAGS_BASE + 15), `addi(R5, PC, 6 + 1)/*ints enabled*/, `mf2(), `mov(R2, R5), `swi(7),
    `mov(R0, R2), `m2f(), `andi(R0, 15), `addi(R0, R0, -15), `expect_z(), `andi(R2, 15), `addi(R2, R2, -15), `expect_z(),

  `addi(SP, SP, 2 * 2),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test resultant flags in flag-modifying instructions:
  // + and/or/xor
  // + rr/rl/sr/sl/asr
  // + neg
  // + adcz
  // + addu
  // + sac
  // + add/sub/adc/sbb
  // + addm/subm
  // = cmp (there're separate tests)
  // = (d)incm/(d)dec (there're separate tests)
  // = add22adc33, cadd24, cadd24adc3z, csub34 (there're separate tests)
  `li(R0, 1),
  `li(R1, 0),
  `li(R3, -1),
  `pushi(-1),
  `pushi(1),
  `pushi(0),

  `and(R0, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `and(R0, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `and(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `and(R1, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `and(R1, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `and(R3, R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `andi(R0, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `andi(R1, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `andi(R1, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `or(R0, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `or(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `or(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `or(R3, R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `or(R3, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `or(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `ori(R0, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `ori(R0, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `ori(R1, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `ori(R3, 0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `ori(R3, 1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `xor(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `xor(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `xor(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `xor(R3, R0), `xor(R3, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `xor(R0, R3), `xor(R0, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `xori(R0, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `xori(R1, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `xori(R3, 0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `xori(R0, 1), `xori(R0, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `xori(R3, 1), `xori(R3, 1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),

  `rr(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `rr(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `rr(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `rr(R1, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `rr(R1, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `rl(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `rl(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `rl(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `rl(R1, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `rl(R1, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sr(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `sr(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `sr(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sr(R1, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sr(R1, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sl(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `sl(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `sl(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sl(R1, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sl(R1, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `asr(R0, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `asr(R3, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `asr(R1, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `asr(R1, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `asr(R1, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `asr(R3, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `asr(R3, R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `sl(R0, R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `sr(R0, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `sli(R1, 2), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `sli(R0, 15), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `sri(R0, 15), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `sri(R1, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `asri(R1, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `asri(R3, 1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `asri(R3, 15), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `rli(R1, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `rli(R0, -1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `rli(R0, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),

  `li16(R4, 'h7FFF),
  `addi(R5, R4, 1),
  `neg(R0), `expect_no(), `expect_c(), `expect_s(), `expect_nz(), `neg(R0),
  `neg(R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `neg(R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(), `neg(R3),
  `neg(R4), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `neg(R4), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `neg(R5), `expect_o(), `expect_c(), `expect_s(), `expect_nz(),

  `clc(),
  `adcz(R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `adcz(R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `adcz(R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `stc(), `adcz(R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(), `addi(R0, R0, -1),
  `stc(), `adcz(R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(), `addi(R1, R1, -1),
  `stc(), `adcz(R3), `expect_no(), `expect_c(), `expect_ns(), `expect_z(), `addi(R3, R3, -1),

  `expect_r16(R0, 1),
  `expect_r16(R1, 0),
  `expect_r16(R3, -1),
  `expect_r16(R4, 'h7FFF),
  `expect_r16(R5, 'h8000),

  `li(R2, 0), `addu(R2, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `addu(R2, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 'h7F), `addu(R2, 'h1FF), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, 'h80), `addu(R2, 'h1FF), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li16(R2, 'h8000), `addu(R2, 'h100), `expect_o(), `expect_c(), `expect_ns(), `expect_z(),

  `li(R2, 0), `sac(R2, R2, 1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 1), `sac(R2, R2, 15), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, 1), `li16(R5, 'h7FFF), `sac(R2, R5, 1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, 2), `li16(R5, 'h7FFF), `sac(R2, R5, 1), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li16(R2, 'h8000), `li16(R5, 'h4000), `sac(R2, R5, 1), `expect_o(), `expect_c(), `expect_ns(), `expect_z(),

  `li(R2, 0), `add(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `add(R2, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 0), `add(R2, R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `add(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `add(R2, R0), `expect_o(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `add(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `add(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `add(R2, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `add(R2, R3), `expect_o(), `expect_c(), `expect_ns(), `expect_nz(),
  `li(R2, -1), `add(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `add(R2, R0), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li(R2, -1), `add(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),

  `li(R2, 0), `addm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `addm(R2, SP, 2), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 0), `addm(R2, SP, 4), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `addm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `addm(R2, SP, 2), `expect_o(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `addm(R2, SP, 4), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `addm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `addm(R2, SP, 2), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `addm(R2, SP, 4), `expect_o(), `expect_c(), `expect_ns(), `expect_nz(),
  `li(R2, -1), `addm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `addm(R2, SP, 2), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li(R2, -1), `addm(R2, SP, 4), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),

  `li(R2, 0), `clc(), `adc(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `clc(), `adc(R2, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 0), `clc(), `adc(R2, R3), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `clc(), `adc(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `clc(), `adc(R2, R0), `expect_o(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `clc(), `adc(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `clc(), `adc(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `clc(), `adc(R2, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `clc(), `adc(R2, R3), `expect_o(), `expect_c(), `expect_ns(), `expect_nz(),
  `li(R2, -1), `clc(), `adc(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `clc(), `adc(R2, R0), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li(R2, -1), `clc(), `adc(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),

  `li(R2, 0), `stc(), `adc(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 0), `stc(), `adc(R2, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 0), `stc(), `adc(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li16(R2, 'h7FFF), `stc(), `adc(R2, R1), `expect_o(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `stc(), `adc(R2, R0), `expect_o(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `stc(), `adc(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `stc(), `adc(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `stc(), `adc(R2, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `stc(), `adc(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, -1), `stc(), `adc(R2, R1), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li(R2, -1), `stc(), `adc(R2, R0), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li(R2, -1), `stc(), `adc(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),

  `li(R2, 0), `addi(R2, R2, +0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `addi(R2, R2, +1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li(R2, 0), `addi(R2, R2, -1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `addi(R2, R2, +0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `addi(R2, R2, +1), `expect_o(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h7FFF), `addi(R2, R2, -1), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `addi(R2, R2, +0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `addi(R2, R2, +1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `addi(R2, R2, -1), `expect_o(), `expect_c(), `expect_ns(), `expect_nz(),
  `li(R2, -1), `addi(R2, R2, +0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `addi(R2, R2, +1), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li(R2, -1), `addi(R2, R2, -1), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),

  `li(R2, 0), `sub(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `sub(R2, R0), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, 0), `sub(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `sub(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `sub(R2, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `sub(R2, R3), `expect_o(), `expect_c(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `sub(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `sub(R2, R0), `expect_o(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `sub(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, -1), `sub(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `sub(R2, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `sub(R2, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),

  `li(R2, 0), `subm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `subm(R2, SP, 2), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, 0), `subm(R2, SP, 4), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `subm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `subm(R2, SP, 2), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `subm(R2, SP, 4), `expect_o(), `expect_c(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `subm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `subm(R2, SP, 2), `expect_o(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `subm(R2, SP, 4), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, -1), `subm(R2, SP, 0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `subm(R2, SP, 2), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `subm(R2, SP, 4), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),

  `li(R2, 0), `clc(), `sbb(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),
  `li(R2, 0), `clc(), `sbb(R2, R0), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, 0), `clc(), `sbb(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `clc(), `sbb(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `clc(), `sbb(R2, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `clc(), `sbb(R2, R3), `expect_o(), `expect_c(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `clc(), `sbb(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li16(R2, 'h8000), `clc(), `sbb(R2, R0), `expect_o(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `clc(), `sbb(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, -1), `clc(), `sbb(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `clc(), `sbb(R2, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `clc(), `sbb(R2, R3), `expect_no(), `expect_nc(), `expect_ns(), `expect_z(),

  `li(R2, 0), `stc(), `sbb(R2, R1), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, 0), `stc(), `sbb(R2, R0), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, 0), `stc(), `sbb(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_z(),
  `li16(R2, 'h7FFF), `stc(), `sbb(R2, R1), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `stc(), `sbb(R2, R0), `expect_no(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h7FFF), `stc(), `sbb(R2, R3), `expect_no(), `expect_c(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `stc(), `sbb(R2, R1), `expect_o(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `stc(), `sbb(R2, R0), `expect_o(), `expect_nc(), `expect_ns(), `expect_nz(),
  `li16(R2, 'h8000), `stc(), `sbb(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),
  `li(R2, -1), `stc(), `sbb(R2, R1), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `stc(), `sbb(R2, R0), `expect_no(), `expect_nc(), `expect_s(), `expect_nz(),
  `li(R2, -1), `stc(), `sbb(R2, R3), `expect_no(), `expect_c(), `expect_s(), `expect_nz(),

  `addi(SP, SP, 3 * 2),
  `expect_r16(R0, 1),
  `expect_r16(R1, 0),
  `expect_r16(R3, -1),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test 16-bit x 16-bit = 16-bit multiplication...
  `li16(R3, 200),/*00C8*/
  `li16(R4, 300),/*012C*/
  `lurpc(R5, 0),
  `addi(PC, R5, 14 + 1), // call mul sub; 60000/*EA60*/
  `expect_r16(R2, 'hEA60),
  `ifndef SPEEDUP_MULDIV
  `j(9), // skip over mul sub
  `else
  `j(7), // skip over mul sub
  `endif

  // multiplication subroutine: R2 = R3 * R4; destroys R0, R3
  `li(R2, 0),
  `li(R0, 16),

  `ifndef SPEEDUP_MULDIV
  `add(R2, R2),
  `add(R3, R3),
  `jnc(1),
  `add(R2, R4),
  `addi(R0, R0, -1),
  `jnz(-6),
  `else
  `add22adc33(),
  `cadd24(),
  `addi(R0, R0, -1),
  `jnz(-4),
  `endif

  `addi(PC, R5, 0),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test 16-bit x 16-bit = 32-bit multiplication...
  `li16(R3, 65432),/*FF98*/
  `li16(R4, 54321),/*D431*/
  `lurpc(R5, 0),
  `addi(PC, R5, 24 + 1), // call mul sub; 3554331672/*D3DACC18*/
  `expect_r16(R2, 'hCC18),
  `expect_r16(R3, 'hD3DA),
  `ifndef SPEEDUP_MULDIV
  `j(10), // skip over mul sub
  `else
  `j(7), // skip over mul sub
  `endif

  // multiplication subroutine: R3:R2 = R3 * R4; destroys R0
  `li(R2, 0),
  `li(R0, 16),

  `ifndef SPEEDUP_MULDIV
  `add(R2, R2),
  `adc(R3, R3),
  `jnc(2),
  `add(R2, R4),
  `adcz(R3),
  `addi(R0, R0, -1),
  `jnz(-7),
  `else
  `add22adc33(),
  `cadd24adc3z(),
  `addi(R0, R0, -1),
  `jnz(-4),
  `endif

  `addi(PC, R5, 0),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test `16-bit / 16-bit = 16-bit quotient : 16-bit remainder` division...
  `li16(R2, 60100),/*EAC4*/
  `li16(R4, 300),/*012C*/
  `jal(11), // call div sub; 200/*00C8*/, 100/*64*/
  `expect_r16(R2, 'h00C8),
  `expect_r16(R3, 'h0064),
  `ifndef SPEEDUP_MULDIV
  `j(11), // skip over div sub
  `else
  `j(9), // skip over div sub
  `endif

  // division subroutine: R2 = R2 / R4; R3 = R2 % R4; destroys R0
  `li(R3, 0),
  `li(R0, 16),

  `ifndef SPEEDUP_MULDIV
  `add(R2, R2),
  `adc(R3, R3),
  `cmp(R3, R4),
  `jc(2),
  `sub(R3, R4),
  `addi(R2, R2, 1),
  `addi(R0, R0, -1),
  `jnz(-8),
  `else
  `add22adc33(),
  `csub34(),
  `adcz(R2),
  `addi(R0, R0, -1),
  `jnz(-5),
  `cpl(R2),
  `endif

  `addi(PC, R5, 0),

  `TEST_PASSED(),
`endif

`ifndef UNDEFINED
  // Test binary to BCD conversion...
  `li16(R3, 65091),/*FE43*/
  `jal(15), // call bin2bcd sub; 20625/*5091*/, 6/*6*/
  `expect_r16(R0, 'h5091),
  `expect_r16(R3, 'h0006),
  `j(25), // skip over bin2bcd sub

  // binary to BCD conversion subroutine: R3=65091 => R3='h0006:R0='h5091; destroys R1, R4
  `const16(1000), `const16(100), `const16(10), `const16(0), // subtrahends
  `addi(R1, PC, -10), // address of second subtrahend (1000) in lwp below
  `li16(R4, 10000), // R4 = first subtrahend

  // main loop {
  `li(R0, -1), // current digit

    // digit loop {
    `addi(R0, R0, 1),
    `csub34(),
    `jnc(-3),
    // }

  `push(R0), // save/push digit
  `lwp(R4, R1), // R4 = next subtrahend
  `addi(R1, R1, 2),
  `or(R4, R4),
  `jnz(-9),       // repeat if non-zero subtrahend
  // }

  // least significant digit is in R3, other 4 are on stack
  `mov(R0, R3),

  `li(R4, 4),

  // loop to collect all digits from stack {
  `pop(R3),
  `rli(R0, -4),
  `xor(R0, R3),

  `addi(R4, R4, -1),
  `jnz(-5),
  // }

  `xor(R0, R3),

  `addi(PC, R5, 0),

  `TEST_PASSED(),
`endif
