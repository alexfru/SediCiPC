/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_isa.c -o tst_isa[.exe]
 *  tst_isa[.exe] tst_isa.bin >tst_isa.lst
 *  bin2hex -in tst_isa.bin -out tst_isa.hex -pa 0x201400 -ep 0x805400
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_isa.c"

#include "asm.h"

#else

#include "hwregs.h"

#define SPEEDUP_MULDIV 01

  /*
   * N.B. all of the code here and stack are expected to be in
   * the very first 16-KB RAM block (memory block 0x80).
   */

#define START_PC 0x5400

#define START_SP (0x4000 - (isrs_src_end - isrs_src_start) * 2)

  // N.B. expecting IRQs masked and interrupts disabled upon start.

  /*
   * Set up a usable stack and a data area in one 16KB block (0x80).
   * Data space address range 0x0000 through 0x3FFF falls under mem selector 4.
   */
  li16(r0, START_SP),
  addi(sp, r0, 0),
  li(r1, 0x80),
  li(r0, 4),
  msr(r0, r1),

#if 01
  // Test loading constants, arithmetic flags, comparison and conditional jumps.
  // Comparison and the conditional jumps are the foundation of tests and business logic.
  // N.B. This test will clear and mask all IRQs, but there should be no
  // important IRQs upon reset prior do initialization of interrupt-
  // generating devices.
  li(r2,  0), mf2(), expect_no(), expect_ns(), expect_nz(), expect_nc(), expect_gu(), expect_ge(), expect_g(),
  li(r2,  1), mf2(), expect_no(), expect_ns(), expect_nz(), expect_c(), expect_leu(), expect_ge(), expect_g(),
  li(r2,  2), mf2(), expect_no(), expect_ns(), expect_z(), expect_nc(), expect_leu(), expect_ge(), expect_le(),
  li(r2,  3), mf2(), expect_no(), expect_ns(), expect_z(), expect_c(), expect_leu(), expect_ge(), expect_le(),
  li(r2,  4), mf2(), expect_no(), expect_s(), expect_nz(), expect_nc(), expect_gu(), expect_l(), expect_le(),
  li(r2,  5), mf2(), expect_no(), expect_s(), expect_nz(), expect_c(), expect_leu(), expect_l(), expect_le(),
  li(r2,  6), mf2(), expect_no(), expect_s(), expect_z(), expect_nc(), expect_leu(), expect_l(), expect_le(),
  li(r2,  7), mf2(), expect_no(), expect_s(), expect_z(), expect_c(), expect_leu(), expect_l(), expect_le(),
  li(r2,  8), mf2(), expect_o(), expect_ns(), expect_nz(), expect_nc(), expect_gu(), expect_l(), expect_le(),
  li(r2,  9), mf2(), expect_o(), expect_ns(), expect_nz(), expect_c(), expect_leu(), expect_l(), expect_le(),
  li(r2, 10), mf2(), expect_o(), expect_ns(), expect_z(), expect_nc(), expect_leu(), expect_l(), expect_le(),
  li(r2, 11), mf2(), expect_o(), expect_ns(), expect_z(), expect_c(), expect_leu(), expect_l(), expect_le(),
  li(r2, 12), mf2(), expect_o(), expect_s(), expect_nz(), expect_nc(), expect_gu(), expect_ge(), expect_g(),
  li(r2, 13), mf2(), expect_o(), expect_s(), expect_nz(), expect_c(), expect_leu(), expect_ge(), expect_g(),
  li(r2, 14), mf2(), expect_o(), expect_s(), expect_z(), expect_nc(), expect_leu(), expect_ge(), expect_le(),
  li(r2, 15), mf2(), expect_o(), expect_s(), expect_z(), expect_c(), expect_leu(), expect_ge(), expect_le(),
  // Also test clc and stc...
  clc(), expect_nc(),
  stc(), expect_c(),
  // And cmp for equality/inequality as well...
  li(r1, 3),
  li(r2, 33),
  cmp(r1, r1), expect_e(),
  cmp(r2, r2), expect_e(),
  cmp(r1, r2), expect_ne(),
  cmp(r2, r1), expect_ne(),
#endif

#if 01
  // Test loading and adding constants...
  // Start with just li and addi...
  li(r0, -64), addi(r0, r0, +63), addi_(100,r0, r0, +1), expect_z(),
  li(r1, -63), addi(r1, r1, +63), expect_z(),
  li(r2,  -1), addi(r2, r2,  +1), expect_z(),
  li(r3,  +0), addi(r3, r3,  +0), expect_z(),
  li(r4,  +1), addi(r4, r4,  -1), expect_z(),
  li(r5, +63), addi(r5, r5, -63), expect_z(),

  // Now also use addu...
  li(r0, 0x000), expect_r16(r0, 0x0000),
  li(r1, 0x011), expect_r16(r1, 0x0011),
  li(r2, 0x022), expect_r16(r2, 0x0022),
  li(r3, 0xFF33), expect_r16(r3, 0xFF33),
  li(r4, 0xFF44), expect_r16(r4, 0xFF44),
  li(r5, 0xFF55), expect_r16(r5, 0xFF55),

  li16(r0, 0xEEEE), expect_r16(r0, 0xEEEE),
  li16(r1, 0xCCCC), expect_r16(r1, 0xCCCC),
  li16(r2, 0xAAAA), expect_r16(r2, 0xAAAA),
  li16(r3, 0x8888), expect_r16(r3, 0x8888),
  li16(r4, 0x6666), expect_r16(r4, 0x6666),
  li16(r5, 0x4444), expect_r16(r5, 0x4444),

  li16(r0, 0x1111), expect_r16(r0, 0x1111),
  li16(r1, 0x3333), expect_r16(r1, 0x3333),
  li16(r2, 0x5555), expect_r16(r2, 0x5555),
  li16(r3, 0x7777), expect_r16(r3, 0x7777),
  li16(r4, 0x9999), expect_r16(r4, 0x9999),
  li16(r5, 0xBBBB), expect_r16(r5, 0xBBBB),

  // Now also use lurpc...
  lurpc(r0, 0x123),
  addi(r1, pc, -2), addu(r1, 0x123),
  cmp(r0, r1), expect_e(),
#endif

#if 01
  // Test mov...
  li16(r0, 0x1111),
  li16(r1, 0x3333),
  li16(r2, 0x5555),
  li16(r3, 0x7777),
  li16(r4, 0x9999),
  li16(r5, 0xBBBB),
  mov(r0, r1), expect_r16(r0, 0x3333),
  mov(r5, r0), expect_r16(r5, 0x3333),
  mov(r1, r4), expect_r16(r1, 0x9999),
  mov(r2, r3), expect_r16(r2, 0x7777),
  mov(r3, r4), expect_r16(r3, 0x9999),
  mov(r4, r0), expect_r16(r4, 0x3333),
#endif

#if 01
  // Some more tests for conditional jumps...
  li(r0, 17),
  clc(),
  jnc(2),
  addi(r0, r0, 1),
  addi(r0, r0, 2),
  addi(r0, r0, 4),
  expect_r16(r0, 21),

  stc(),
  jnc(2),
  addi(r0, r0, 1),
  addi(r0, r0, 2),
  addi(r0, r0, 4),
  expect_r16(r0, 28),

  clc(),
  jc(2),
  addi(r0, r0, 1),
  addi(r0, r0, 2),
  addi(r0, r0, 4),
  expect_r16(r0, 35),

  stc(),
  jc(2),
  addi(r0, r0, 1),
  addi(r0, r0, 2),
  addi(r0, r0, 4),
  expect_r16(r0, 39),

  stc(),
  jc(2),
  addi(r0, r0, 8),
  clc(),
  jc(-3),
  expect_r16(r0, 47),
#endif

#if 01
  // Test j, nop...
  li(r0, 42),
  j(2),
  addi(r0, r0, 1),
  addi(r0, r0, 2),
  addi(r0, r0, 4),
  expect_r16(r0, 46),

  addi(r0, r0, 8),
  nop(),
  expect_r16(r0, 54),

  j(2),
  addi(r0, r0, 16),
  j(1),
  j(-3),
  expect_r16(r0, 70),
#endif

#if 01
  // Test jal...
  li(r0, 42),
  addi(r3, pc, 2),   // r3 points to first skipped addi()
  jal(2),            // r5 points to first skipped addi()
  addi(r0, r0, 1),   // skipped
  addi(r0, r0, 2),   // skipped
  addi(r0, r0, 4),   // executed
  expect_r16(r0, 46),
  cmp(r5, r3),
  expect_e(),

  addi(r3, pc, 12),  // r3 points to expect_r16()
  jal(4),
  addi(r0, r0, 16),
  cmp(r5, r3),
  expect_e(),
  jal(1),
  jal(-5),           // r5 points to expect_r16()
  expect_r16(r0, 62),
#endif

#if 01
  // Test basic ALU operations (reg & imm)...
  li(r1, -1),
  li(r2, 0xAA),
  li16(r3, 0x7C33),
  mov(r4, r3),

  andi(r1, 0x55), expect_nz(), expect_r16(r1, 0x0055),
  andi(r2, 0x55), expect_z(),  expect_r16(r2, 0x0000),
  ori(r3, 0x45),  expect_nz(), expect_r16(r3, 0x7C77),
  xori(r4, 0x7A), expect_nz(), expect_r16(r4, 0x7C49),
#endif

#if 01
  // Test writing to RAM (stack)...
  addi(sp, sp, -2),
  li16(r0, 0x1234), sw(r0, sp, 0),
  lw(r1, sp, 0), expect_r16(r1, 0x1234),
  li16(r0, 0xEDCB), sw(r0, sp, 0),
  lw(r1, sp, 0), expect_r16(r1, 0xEDCB),
  addi(sp, sp, 2),
#endif

#if 01
  // Test push/pop...
  mov(r0, sp),
  expect_r16(r0, START_SP),
  pushi(-64),
  pushi(63),
  mov(r0, sp),
  expect_r16(r0, START_SP - 2 * 2),
  lw(r0, sp, 0), expect_r16(r0, 0x003F),
  lw(r0, sp, 2), expect_r16(r0, 0xFFC0),
  pop(r0), // 003F
  pop(r1), // FFC0
  expect_r16(r0, 0x003F),
  expect_r16(r1, 0xFFC0),
  mov(r0, sp),
  expect_r16(r0, START_SP),

  li16(r0, 0x1111),
  li16(r1, 0x3333),
  li16(r2, 0x5555),
  li16(r3, 0x7777),
  li16(r4, 0x9999),
  li16(r5, 0xBBBB),
  push(r0),
  push(r1),
  push(r2),
  push(r3),
  push(r4),
  push(r5),
  mov(r0, sp),
  expect_r16(r0, START_SP - 6 * 2),
  lw(r1, sp, 0), expect_r16(r1, 0xBBBB),
  lw(r1, sp, 5 * 2), expect_r16(r1, 0x1111),
  pop(r0),
  pop(r1),
  pop(r2),
  pop(r3),
  pop(r4),
  pop(r5),
  expect_r16(r0, 0xBBBB),
  expect_r16(r1, 0x9999),
  expect_r16(r2, 0x7777),
  expect_r16(r3, 0x5555),
  expect_r16(r4, 0x3333),
  expect_r16(r5, 0x1111),
  mov(r0, sp),
  expect_r16(r0, START_SP),
#endif

#if 01
  // Test unary operations...
  li(r0, 0x7F),
  li16(r1, 0x5555),
  li16(r2, 0xFF7F),
  mov(r3, r2),
  li(r4, 0x80),
  mov(r5, r4),
  neg(r0), expect_r16(r0, 0xFF81),
  cpl(r1), expect_r16(r1, 0xAAAA),
  zxtb(r2), expect_r16(r2, 0x007F),
  sxtb(r3), expect_r16(r3, 0x007F),
  zxtb(r4), expect_r16(r4, 0x0080),
  sxtb(r5), expect_r16(r5, 0xFF80),
#endif

#if 01
  // Test basic ALU operations (reg & reg)...
  li16(r1, 0x3FFC),
  li16(r0, 0xCFF3),
  mov(r2, r0),
  mov(r3, r0),
  mov(r4, r0),
  mov(r5, r0),
  add(r0, r1), expect_r16(r0, 0x0FEF),
  sub(r2, r1), expect_r16(r2, 0x8FF7),
  and(r3, r1), expect_r16(r3, 0x0FF0),
  or(r4, r1),  expect_r16(r4, 0xFFFF),
  xor(r5, r1), expect_r16(r5, 0xF00F),
#endif

#if 01
  // Test add/sub, adc/sbb, addi, adcz with different carry-ins...
  li(r1, 1),
  li(r2, 3),
  mov(r3, r2),
  mov(r4, r2),
  mov(r5, r2),

  stc(),
  add(r2, r1), expect_r16(r2, 0x0004),
  clc(),
  add(r2, r1), expect_r16(r2, 0x0005),
  stc(),
  adc(r3, r1), expect_r16(r3, 0x0005),
  clc(),
  adc(r3, r1), expect_r16(r3, 0x0006),
  stc(),
  sub(r4, r1), expect_r16(r4, 0x0002),
  clc(),
  sub(r4, r1), expect_r16(r4, 0x0001),
  stc(),
  sbb(r5, r1), expect_r16(r5, 0x0001),
  clc(),
  sbb(r5, r1), expect_r16(r5, 0x0000),

  li(r2, 3),
  mov(r3, r2),
  mov(r4, r2),
  mov(r5, r2),

  stc(),
  addi(r2, r2, 1), expect_r16(r2, 0x0004),
  clc(),
  addi(r2, r2, 1), expect_r16(r2, 0x0005),

  li(r1, 3),
  mov(r2, r1),
  stc(),
  adcz(r1), expect_r16(r1, 0x0004),
  clc(),
  adcz(r2), expect_r16(r2, 0x0003),
#endif

#if 01
  // Test cmp and conditional jumps...
  li(r1, -1),
  li(r2, 0),
  li(r3, 1),
  cmp(r1, r1), expect_e(),  expect_le(), expect_ge(), expect_leu(), expect_geu(),
  cmp(r1, r2), expect_ne(), expect_l(),  expect_le(), expect_gu(),  expect_geu(),
  cmp(r1, r3), expect_ne(), expect_l(),  expect_le(), expect_gu(),  expect_geu(),
  cmp(r2, r1), expect_ne(), expect_g(),  expect_ge(), expect_lu(),  expect_leu(),
  cmp(r2, r2), expect_e(),  expect_le(), expect_ge(), expect_leu(), expect_geu(),
  cmp(r2, r3), expect_ne(), expect_l(),  expect_le(), expect_lu(),  expect_leu(),
  cmp(r3, r1), expect_ne(), expect_g(),  expect_ge(), expect_lu(),  expect_leu(),
  cmp(r3, r2), expect_ne(), expect_g(),  expect_ge(), expect_gu(),  expect_geu(),
  cmp(r3, r3), expect_e(),  expect_le(), expect_ge(), expect_leu(), expect_geu(),

  cmpi(r1, -1), expect_e(),  expect_le(), expect_ge(), expect_leu(), expect_geu(),
  cmpi(r1, +0), expect_ne(), expect_l(),  expect_le(), expect_gu(),  expect_geu(),
  cmpi(r1, +1), expect_ne(), expect_l(),  expect_le(), expect_gu(),  expect_geu(),
  cmpi(r2, -1), expect_ne(), expect_g(),  expect_ge(), expect_lu(),  expect_leu(),
  cmpi(r2, +0), expect_e(),  expect_le(), expect_ge(), expect_leu(), expect_geu(),
  cmpi(r2, +1), expect_ne(), expect_l(),  expect_le(), expect_lu(),  expect_leu(),
  cmpi(r3, -1), expect_ne(), expect_g(),  expect_ge(), expect_lu(),  expect_leu(),
  cmpi(r3, +0), expect_ne(), expect_g(),  expect_ge(), expect_gu(),  expect_geu(),
  cmpi(r3, +1), expect_e(),  expect_le(), expect_ge(), expect_leu(), expect_geu(),
#endif

#if 01
  // Test shifts...
  li(r0, -1),

  li16(r1, 0x8765),
  mov(r2, r1),

  li(r3, 8),
  rl(r1, r3), expect_r16(r1, 0x6587),
  rr(r2, r3), expect_r16(r2, 0x6587),

  li(r3, 4),
  rl(r1, r3), expect_r16(r1, 0x5876),
  rr(r2, r3), expect_r16(r2, 0x7658),

  sl(r1, r3), expect_r16(r1, 0x8760),
  sr(r2, r3), expect_r16(r2, 0x0765),

  li16(r4, 0x8888),
  mov(r5, r4),
  li(r3, 1),
  sl(r4, r3), expect_r16(r4, 0x1110),
  sr(r5, r3), expect_r16(r5, 0x4444),

  li(r3, 2),
  sl(r4, r3), expect_r16(r4, 0x4440),
  sr(r5, r3), expect_r16(r5, 0x1111),

  li16(r1, 0x8765),
  mov(r2, r1),
  li(r3, 4),
  asr(r1, r3), expect_r16(r1, 0xF876),
  sr(r2, r3),  expect_r16(r2, 0x0876),
  li(r3, 8),
  asr(r1, r3), expect_r16(r1, 0xFFF8),
  sr(r2, r3),  expect_r16(r2, 0x0008),
  li(r3, 2),
  asr(r1, r3), expect_r16(r1, 0xFFFE),
  sr(r2, r3),  expect_r16(r2, 0x0002),
  li(r3, 1),
  asr(r1, r3), expect_r16(r1, 0xFFFF),
  sr(r2, r3),  expect_r16(r2, 0x0001),

  li16(r1, 0x8765),
  mov(r2, r1),
  mov(r3, r1),
  mov(r4, r1),
  rli(r1, 4),  expect_r16(r1, 0x7658),
  sli(r2, 4),  expect_r16(r2, 0x7650),
  sri(r3, 4),  expect_r16(r3, 0x0876),
  asri(r4, 4), expect_r16(r4, 0xF876),
#endif

#if 01
  // Test sac...
  li(r1, 3),
  li(r5, 5),
  sac(r1, r5, 7), expect_r16(r1, 0x0283),
  li(r4, 7),
  li(r2, 3),
  sac(r4, r2, 5), expect_r16(r4, 0x0067),
  li(r0, 3),
  sac(r0, r0, 5), expect_r16(r0, 0x0063),
  li(r3, 0x55),
  sac(r3, r0, 8), expect_r16(r3, 0x6355),
  li(r2, 10),
  li(r5, 9),
  sac(r2, r5, 3),
  sac(r2, r5, 1), expect_r16(r2, 0x0064),
#endif

#if 01
  // Test `add r, r, simm7` with pc being one of the operands,
  // also test linking...
  li(r5, 1),
  addi(r1, pc, 2),   // r1 points to expect_e()
  cmp(r1, pc),
  expect_e(),
  expect_r16(r5, 0x0001),

  li(r2, 0),
  addi(r1, pc, 0),   // r1 points to next addi()
  addi(pc, r1, 4),   // jump to executed
  addi(r2, r2, 1),   // skipped
  addi(r2, r2, 2),   // executed
  expect_r16(r2, 0x0002),
  expect_r16(r5, 0x0001),

  li(r2, 0),
  addi(r1, pc, 0),     // r1 points to next addi()
  addi(r3, pc, 2),     // r3 points to skipped addi()
  addi(pc, r1, 6 + 1), // jump to executed and link to skipped
  addi(r2, r2, 1),     // skipped
  addi(r2, r2, 2),     // executed
  expect_r16(r2, 0x0002),
  cmp(r5, r3),
  expect_e(),
#endif

#if 01
  // Some more load/store tests...
  addi(sp, sp, -2),
  li(r0, -256),
  sw(r0, sp, 0),
  mov(r0, sp),
  lb(r1, sp, 0), expect_r16(r1, 0x0000),
  lb(r2, r0, 1), expect_r16(r2, 0x00FF),
  sb(r1, sp, 1),
  sb(r2, r0, 0),
  lb(r1, sp, 0), expect_r16(r1, 0x00FF),
  lb(r2, r0, 1), expect_r16(r2, 0x0000),
  addi(sp, sp, 2),
#endif

#if 01
  // Test pc-relative addressing in loads and stores...
  lb(r1, pc, -2), expect_r16(r1, 0x00FE),
  lb(r1, pc, -1), expect_r16(r1, 0x0007),
  lw(r1, pc, -2), expect_r16(r1, 0x27FE),
  addi(r0, pc, 0), lwp(r1, r0), expect_r16(r1, 0xE461),
  jal(1), // r5 = address of the following "constant"
  const16(0x1234),
  lw(r0, pc, -4), expect_r16(r0, 0x1234),
  li16(r0, 0x4321), sw(r0, pc, -20), lw(r1, pc, -22), expect_r16(r1, 0x4321),
  lwp(r2, r5), expect_r16(r2, 0x4321),
  li16(r2, 0x1234), swp(r2, r5), lwp(r0, r5), expect_r16(r0, 0x1234),
  lw(r1, pc, -64), expect_r16(r1, 0x1234),
  jal(1), // r5 = address of the following "constant"
  const16(0x1234),
  addi(r4, r5, 1), // r4 points to "constant's" MSB
  lbp(r2, r5), expect_r16(r2, 0x0034),
  lbp(r3, r4), expect_r16(r3, 0x0012),
  sbp(r3, r5), lwp(r0, r5), expect_r16(r0, 0x1212),
  sbp(r2, r4), lwp(r0, r5), expect_r16(r0, 0x3412),
#endif

#if 01
  // Test subroutine prolog/epilog helpers...
  li(r0, 0),
  li(r1, 0),
  li(r2, 222),
  li(r3, 0333),
  mov(r4, sp),
  pushi16(0xBB11),
  pushi16(0xAA00),
  jal(23),
  expect_r16(r0, 0xAA00),
  expect_r16(r1, 0xBB11),
  expect_r16(r2, 222),
  expect_r16(r3, 0333),
  cmp(r4, sp), expect_e(),
  j(16),
  addi(sp, sp, -8),
  sw(r2, sp, 6),
  sw(r3, sp, 4),
  ss5r(r4),
  lw(r0, sp, 8),
  lw(r1, sp, 10),
  neg(r2),
  neg(r3),
  neg(r4),
  neg(r5),
  ls5r(r4),
  lw(r3, sp, 4),
  lw(r2, sp, 6),
  last(12),
#endif

#if 01
//#define FLAGS_BASE -16
#define FLAGS_BASE 0
  // Test writing to the Flags reg, focusing on the arithmetic flags...
  li(r2, FLAGS_BASE + 0), // -16 to keep IRQs unmasked
  mov(r1, r2),
  mf2(),
  m2f(),
  xor(r1, r2), rli(r1, 6), sli(r1, 6), expect_z(), expect_r16(r1, 0),
  li(r2, FLAGS_BASE + 1),
  mov(r1, r2),
  mf2(),
  m2f(),
  xor(r1, r2), rli(r1, 6), sli(r1, 6), expect_z(), expect_r16(r1, 0),
  li(r2, FLAGS_BASE + 2),
  mov(r1, r2),
  mf2(),
  m2f(),
  xor(r1, r2), rli(r1, 6), sli(r1, 6), expect_z(), expect_r16(r1, 0),
  li(r2, FLAGS_BASE + 4),
  mov(r1, r2),
  mf2(),
  m2f(),
  xor(r1, r2), rli(r1, 6), sli(r1, 6), expect_z(), expect_r16(r1, 0),
  li(r2, FLAGS_BASE + 8),
  mov(r1, r2),
  mf2(),
  m2f(),
  xor(r1, r2), rli(r1, 6), sli(r1, 6), expect_z(), expect_r16(r1, 0),
  li(r2, FLAGS_BASE + 15),
  mov(r1, r2),
  mf2(),
  m2f(),
  xor(r1, r2), rli(r1, 6), sli(r1, 6), expect_z(), expect_r16(r1, 0),
#undef FLAGS_BASE
#endif

#if 01
  // Make the necessary ISRs are accessible at the end of program/code space.
  li(r0, 3),
  li(r1, 0x80),
  msr(r0, r1), // code selector 3 (which covers PC range 0xC000 to 0xFFFF)
               // points to the same 16-KB memory block 0x80
  addi(r1, pc, 0),
label(isrs_src_start_base)
  // r1 = source addr in code space:
  addi16(r1, (isrs_src_start - isrs_src_start_base) * 2),
  li16(r2, START_SP), // r2 = dest addr in data space
  li(r3, isrs_src_end - isrs_src_start),
label(isr_neg5_copy)
    lwp(r0, r1),
    sw(r0, r2, 0),
    addi(r1, r1, 2),
    addi(r2, r2, 2),
    addi(r3, r3, -1),
    jnz_label(isr_neg5_copy)

  // Test swi/reti and the interrupt enable flag...
  // Check that interrupts are disabled...
  swi(isr_neg12_src - isrs_src_end),
  expect_r16(r0, 0x4321),
  andi(r1, 1), expect_z(), // expecting interrupts disabled
  // Enable interrupts and check that they are enabled...
  addi(r2, pc, 2 + /*ints enabled*/1), swi(isr_neg5_src - isrs_src_end),
  swi(isr_neg12_src - isrs_src_end),
  expect_r16(r0, 0x4321),
  andi(r1, 1), expect_nz(), // expecting interrupts enabled
  // Disable interrupts and check that they are disabled...
  addi(r2, pc, 2 + /*ints enabled*/0), swi(isr_neg5_src - isrs_src_end),
  swi(isr_neg12_src - isrs_src_end),
  expect_r16(r0, 0x4321),
  andi(r1, 1), expect_z(), // expecting interrupts disabled

  // Test flags preservation in flag-preserving instructions:
  // + push/pop, lx/sx,
  // + li, lurpc, mov, last
  // + zxt/sxt, cpl
  // + `add sp/pc, r, simm7`, `addu sp, imm9`
  // + j<cond>, j, jal
  // + mrs/msr
  // + swi/reti
  // + mf2/m2f

  addi(sp, sp, -2 * 2),

  // N.B. loading -16 to the flags register to keep IRQs unmasked.
//#define FLAGS_BASE -16
#define FLAGS_BASE 0
  li(r2, FLAGS_BASE), mf2(), push(r0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), pushi(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), pop(r0), pop_(100,r0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), lb(r0, sp, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), sb(r0, sp, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), lw(r0, sp, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), sw(r0, sp, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), li_(100,r0, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), lurpc(r0, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), mov(r0, r1), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 4), mf2(), last(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), zxtb(r2), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), sxtb(r2), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), cpl(r2), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), addi(sp, sp, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), mov(r0, sp), addi(sp, r0, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 4), mf2(), addi_(100,pc, r5, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 4), mf2(), addi_(100,pc, r5, 1), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), addu(sp, 0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jc(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jz(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), js(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jo(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jleu(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jl(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jle(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jnc(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jnz(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jns(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jno(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jgu(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jge(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jg(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), j(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jal(0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), li_(100,r0, 4), mf2(), mrs(r1, r0), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), li_(100,r0, 4), mf2(), msr(r0, r1), m2f(), andi(r2, 15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 6 + /*ints enabled*/0), mf2(), mov(r2, r5),
    swi(isr_neg5_src - isrs_src_end),
    mov(r0, r2), m2f(), andi(r0, 15), expect_z(), andi_(100,r2, 15), expect_z_(101),
#undef FLAGS_BASE

  // N.B. loading -1 to the flags register to keep IRQs unmasked.
//#define FLAGS_BASE -1
#define FLAGS_BASE 15
  li(r2, FLAGS_BASE), mf2(), push(r0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), pushi(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), pop(r0), pop_(100,r0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), lb(r0, sp, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), sb(r0, sp, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), lw(r0, sp, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), sw(r0, sp, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), li_(100,r0, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), lurpc(r0, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), mov(r0, r1), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 4), mf2(), last(0), m2f(), andi(r2, 15), addi_(100,r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), zxtb(r2), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), sxtb(r2), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), cpl(r2), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), addi(sp, sp, 0), m2f(), andi(r2, 15), addi_(100,r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), mov(r0, sp), addi(sp, r0, 0), m2f(), andi(r2, 15), addi_(100,r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 4), mf2(), addi_(100,pc, r5, 0), m2f(), andi(r2, 15), addi_(101,r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 4), mf2(), addi_(100,pc, r5, 1), m2f(), andi(r2, 15), addi_(101,r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), addu(sp, 0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jc(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jz(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), js(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jo(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jleu(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jl(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jle(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jnc(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jnz(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jns(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jno(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jgu(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jge(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jg(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), j(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), mf2(), jal(0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), li_(100,r0, 4), mf2(), mrs(r1, r0), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), li_(100,r0, 4), mf2(), msr(r0, r1), m2f(), andi(r2, 15), addi(r2, r2, -15), expect_z(),
  li(r2, FLAGS_BASE), addi(r5, pc, 6 + /*ints enabled*/0), mf2(), mov(r2, r5),
    swi(isr_neg5_src - isrs_src_end),
    mov(r0, r2), m2f(), andi(r0, 15), addi(r0, r0, -15), expect_z(), andi_(100,r2, 15), addi_(101,r2, r2, -15), expect_z_(102),
#undef FLAGS_BASE

  addi(sp, sp, 2 * 2),
#endif

#if 01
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
  li(r0, 1),
  li(r1, 0),
  li(r3, -1),
  pushi(-1),
  pushi(1),
  pushi(0),

  and(r0, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  and(r0, r3), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  and(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  and(r1, r0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  and(r1, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),
  and(r3, r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  andi(r0, 1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  andi(r1, 0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  andi(r1, 1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  or(r0, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  or(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  or(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  or(r3, r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  or(r3, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  or(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  ori(r0, 1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  ori(r0, 0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  ori(r1, 0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  ori(r3, 0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  ori(r3, 1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  xor(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  xor(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  xor(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  xor(r3, r0), xor_(100,r3, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  xor(r0, r3), xor_(100,r0, r3), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  xori(r0, 0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  xori(r1, 0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  xori(r3, 0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  xori(r0, 1), xori_(100,r0, 1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  xori(r3, 1), xori_(100,r3, 1), expect_no(), expect_nc(), expect_s(), expect_nz(),

  rr(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  rr(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  rr(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  rr(r1, r0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  rr(r1, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),
  rl(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  rl(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  rl(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  rl(r1, r0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  rl(r1, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sr(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  sr(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  sr(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sr(r1, r0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sr(r1, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sl(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  sl(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  sl(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sl(r1, r0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sl(r1, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),
  asr(r0, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  asr(r3, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  asr(r1, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  asr(r1, r0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  asr(r1, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),
  asr(r3, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  asr(r3, r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  sl(r0, r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  sr(r0, r3), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  sli(r1, 2), expect_no(), expect_nc(), expect_ns(), expect_z(),
  sli(r0, 15), expect_no(), expect_nc(), expect_s(), expect_nz(),
  sri(r0, 15), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  sri(r1, 1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  asri(r1, 1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  asri(r3, 1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  asri(r3, 15), expect_no(), expect_nc(), expect_s(), expect_nz(),
  rli(r1, 1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  rli(r0, -1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  rli(r0, 1), expect_no(), expect_nc(), expect_ns(), expect_nz(),

  li16(r4, 0x7FFF),
  addi(r5, r4, 1),
  neg(r0), expect_no(), expect_c(), expect_s(), expect_nz(), neg_(100,r0),
  neg(r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  neg(r3), expect_no(), expect_c(), expect_ns(), expect_nz(), neg_(100,r3),
  neg(r4), expect_no(), expect_c(), expect_s(), expect_nz(),
  neg(r4), expect_no(), expect_c(), expect_ns(), expect_nz(),
  neg(r5), expect_o(), expect_c(), expect_s(), expect_nz(),

  clc(),
  adcz(r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  adcz(r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  adcz(r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  stc(), adcz(r0), expect_no(), expect_nc(), expect_ns(), expect_nz(), addi(r0, r0, -1),
  stc(), adcz(r1), expect_no(), expect_nc(), expect_ns(), expect_nz(), addi(r1, r1, -1),
  stc(), adcz(r3), expect_no(), expect_c(), expect_ns(), expect_z(), addi(r3, r3, -1),

  expect_r16(r0, 1),
  expect_r16(r1, 0),
  expect_r16(r3, -1),
  expect_r16(r4, 0x7FFF),
  expect_r16(r5, 0x8000),

  li(r2, 0), addu(r2, 0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), addu(r2, 1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0x7F), addu(r2, 0x1FF), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, 0x80), addu(r2, 0x1FF), expect_no(), expect_c(), expect_ns(), expect_z(),
  li16(r2, 0x8000), addu(r2, 0x100), expect_o(), expect_c(), expect_ns(), expect_z(),

  li(r2, 0), sac(r2, r2, 1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 1), sac(r2, r2, 15), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, 1), li16(r5, 0x7FFF), sac(r2, r5, 1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, 2), li16(r5, 0x7FFF), sac(r2, r5, 1), expect_no(), expect_c(), expect_ns(), expect_z(),
  li16(r2, 0x8000), li16_(100,101,r5, 0x4000), sac(r2, r5, 1), expect_o(), expect_c(), expect_ns(), expect_z(),

  li(r2, 0), add(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), add(r2, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0), add(r2, r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), add(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), add(r2, r0), expect_o(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), add(r2, r3), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), add(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), add(r2, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), add(r2, r3), expect_o(), expect_c(), expect_ns(), expect_nz(),
  li(r2, -1), add(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), add(r2, r0), expect_no(), expect_c(), expect_ns(), expect_z(),
  li(r2, -1), add(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),

  li(r2, 0), addm(r2, sp, 0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), addm(r2, sp, 2), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0), addm(r2, sp, 4), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), addm(r2, sp, 0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), addm(r2, sp, 2), expect_o(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), addm(r2, sp, 4), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), addm(r2, sp, 0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), addm(r2, sp, 2), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), addm(r2, sp, 4), expect_o(), expect_c(), expect_ns(), expect_nz(),
  li(r2, -1), addm(r2, sp, 0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), addm(r2, sp, 2), expect_no(), expect_c(), expect_ns(), expect_z(),
  li(r2, -1), addm(r2, sp, 4), expect_no(), expect_c(), expect_s(), expect_nz(),

  li(r2, 0), clc(), adc(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), clc(), adc(r2, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0), clc(), adc(r2, r3), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), clc(), adc(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), clc(), adc(r2, r0), expect_o(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), clc(), adc(r2, r3), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), clc(), adc(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), clc(), adc(r2, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), clc(), adc(r2, r3), expect_o(), expect_c(), expect_ns(), expect_nz(),
  li(r2, -1), clc(), adc(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), clc(), adc(r2, r0), expect_no(), expect_c(), expect_ns(), expect_z(),
  li(r2, -1), clc(), adc(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),

  li(r2, 0), stc(), adc(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0), stc(), adc(r2, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0), stc(), adc(r2, r3), expect_no(), expect_c(), expect_ns(), expect_z(),
  li16(r2, 0x7FFF), stc(), adc(r2, r1), expect_o(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), stc(), adc(r2, r0), expect_o(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), stc(), adc(r2, r3), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), stc(), adc(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), stc(), adc(r2, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), stc(), adc(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, -1), stc(), adc(r2, r1), expect_no(), expect_c(), expect_ns(), expect_z(),
  li(r2, -1), stc(), adc(r2, r0), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li(r2, -1), stc(), adc(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),

  li(r2, 0), addi(r2, r2, +0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), addi(r2, r2, +1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li(r2, 0), addi(r2, r2, -1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), addi(r2, r2, +0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), addi(r2, r2, +1), expect_o(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x7FFF), addi(r2, r2, -1), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), addi(r2, r2, +0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), addi(r2, r2, +1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), addi(r2, r2, -1), expect_o(), expect_c(), expect_ns(), expect_nz(),
  li(r2, -1), addi(r2, r2, +0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), addi(r2, r2, +1), expect_no(), expect_c(), expect_ns(), expect_z(),
  li(r2, -1), addi(r2, r2, -1), expect_no(), expect_c(), expect_s(), expect_nz(),

  li(r2, 0), sub(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), sub(r2, r0), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, 0), sub(r2, r3), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), sub(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), sub(r2, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), sub(r2, r3), expect_o(), expect_c(), expect_s(), expect_nz(),
  li16(r2, 0x8000), sub(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), sub(r2, r0), expect_o(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), sub(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, -1), sub(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), sub(r2, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), sub(r2, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),

  li(r2, 0), subm(r2, sp, 0), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), subm(r2, sp, 2), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, 0), subm(r2, sp, 4), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), subm(r2, sp, 0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), subm(r2, sp, 2), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), subm(r2, sp, 4), expect_o(), expect_c(), expect_s(), expect_nz(),
  li16(r2, 0x8000), subm(r2, sp, 0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), subm(r2, sp, 2), expect_o(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), subm(r2, sp, 4), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, -1), subm(r2, sp, 0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), subm(r2, sp, 2), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), subm(r2, sp, 4), expect_no(), expect_nc(), expect_ns(), expect_z(),

  li(r2, 0), clc(), sbb(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_z(),
  li(r2, 0), clc(), sbb(r2, r0), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, 0), clc(), sbb(r2, r3), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), clc(), sbb(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), clc(), sbb(r2, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), clc(), sbb(r2, r3), expect_o(), expect_c(), expect_s(), expect_nz(),
  li16(r2, 0x8000), clc(), sbb(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li16(r2, 0x8000), clc(), sbb(r2, r0), expect_o(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), clc(), sbb(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, -1), clc(), sbb(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), clc(), sbb(r2, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), clc(), sbb(r2, r3), expect_no(), expect_nc(), expect_ns(), expect_z(),

  li(r2, 0), stc(), sbb(r2, r1), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, 0), stc(), sbb(r2, r0), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, 0), stc(), sbb(r2, r3), expect_no(), expect_c(), expect_ns(), expect_z(),
  li16(r2, 0x7FFF), stc(), sbb(r2, r1), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), stc(), sbb(r2, r0), expect_no(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x7FFF), stc(), sbb(r2, r3), expect_no(), expect_c(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), stc(), sbb(r2, r1), expect_o(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), stc(), sbb(r2, r0), expect_o(), expect_nc(), expect_ns(), expect_nz(),
  li16(r2, 0x8000), stc(), sbb(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),
  li(r2, -1), stc(), sbb(r2, r1), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), stc(), sbb(r2, r0), expect_no(), expect_nc(), expect_s(), expect_nz(),
  li(r2, -1), stc(), sbb(r2, r3), expect_no(), expect_c(), expect_s(), expect_nz(),

  addi(sp, sp, 3 * 2),
  expect_r16(r0, 1),
  expect_r16(r1, 0),
  expect_r16(r3, -1),
#endif

#if 01
  // Test 16-bit x 16-bit = 16-bit multiplication...
  li16(r3, 200/*00C8*/),
  li16(r4, 300/*012C*/),
  lurpc(r5, 0),
  addi(pc, r5, 14 + 1), // call mul sub; 60000/*EA60*/
  expect_r16(r2, 0xEA60),
  #if !SPEEDUP_MULDIV
  j(9), // skip over mul sub
  #else
  j(7), // skip over mul sub
  #endif

  // multiplication subroutine: r2 = r3 * r4; destroys r0, r3
  li(r2, 0),
  li(r0, 16),

  #if !SPEEDUP_MULDIV
  add(r2, r2),
  add(r3, r3),
  jnc(1),
  add(r2, r4),
  addi(r0, r0, -1),
  jnz(-6),
  #else
  add22adc33(),
  cadd24(),
  addi(r0, r0, -1),
  jnz(-4),
  #endif

  addi(pc, r5, 0),
#endif

#if 01
  // Test 16-bit x 16-bit = 32-bit multiplication...
  li16(r3, 65432/*FF98*/),
  li16(r4, 54321/*D431*/),
  lurpc(r5, 0),
  addi(pc, r5, 24 + 1), // call mul sub; 3554331672/*D3DACC18*/
  expect_r16(r2, 0xCC18),
  expect_r16(r3, 0xD3DA),
  #if !SPEEDUP_MULDIV
  j(10), // skip over mul sub
  #else
  j(7), // skip over mul sub
  #endif

  // multiplication subroutine: r3:r2 = r3 * r4; destroys r0
  li(r2, 0),
  li(r0, 16),

  #if !SPEEDUP_MULDIV
  add(r2, r2),
  adc(r3, r3),
  jnc(2),
  add(r2, r4),
  adcz(r3),
  addi(r0, r0, -1),
  jnz(-7),
  #else
  add22adc33(),
  cadd24adc3z(),
  addi(r0, r0, -1),
  jnz(-4),
  #endif

  addi(pc, r5, 0),
#endif

#if 01
  // Test `16-bit / 16-bit = 16-bit quotient : 16-bit remainder` division...
  li16(r2, 60100/*EAC4*/),
  li16(r4, 300/*012C*/),
  jal(11), // call div sub; 200/*00C8*/, 100/*64*/
  expect_r16(r2, 0x00C8),
  expect_r16(r3, 0x0064),
  #if !SPEEDUP_MULDIV
  j(11), // skip over div sub
  #else
  j(9), // skip over div sub
  #endif

  // division subroutine: r2 = r2 / r4; r3 = r2 % r4; destroys r0
  li(r3, 0),
  li(r0, 16),

  #if !SPEEDUP_MULDIV
  add(r2, r2),
  adc(r3, r3),
  cmp(r3, r4),
  jc(2),
  sub(r3, r4),
  addi(r2, r2, 1),
  addi(r0, r0, -1),
  jnz(-8),
  #else
  add22adc33(),
  csub34(),
  adcz(r2),
  addi(r0, r0, -1),
  jnz(-5),
  cpl(r2),
  #endif

  addi(pc, r5, 0),
#endif

#if 01
  // Test binary to BCD conversion...
  li16(r3, 65091/*FE43*/),
  jal(15), // call bin2bcd sub; 20625/*5091*/, 6/*6*/
  expect_r16(r0, 0x5091),
  expect_r16(r3, 0x0006),
  j(25), // skip over bin2bcd sub

  // binary to BCD conversion subroutine: r3=65091 => r3=0x0006:r0=0x5091; destroys r1, r4
  const16x4(1000, 100, 10, 0), // subtrahends
  addi(r1, pc, -10), // address of second subtrahend (1000) in lwp below
  li16(r4, 10000), // r4 = first subtrahend

  // main loop {
  li(r0, -1), // current digit

    // digit loop {
    addi(r0, r0, 1),
    csub34(),
    jnc(-3),
    // }

  push(r0), // save/push digit
  lwp(r4, r1), // r4 = next subtrahend
  addi(r1, r1, 2),
  or(r4, r4),
  jnz(-9),       // repeat if non-zero subtrahend
  // }

  // least significant digit is in r3, other 4 are on stack
  mov(r0, r3),

  li(r4, 4),

  // loop to collect all digits from stack {
  pop(r3),
  rli(r0, -4),
  xor(r0, r3),

  addi(r4, r4, -1),
  jnz(-5),
  // }

  xor(r0, r3),

  addi(pc, r5, 0),
#endif

  jal_label(msg_end)
  const8x8('P','A','S','S','!','\r','\n','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)


  j_abs(0), // go back to the boot loader


label(isrs_src_start)

  // SWI -12 ISR:
  //   outs:
  //     r0 = 0x4321
  //     r1 bit 0 = interrupt enable flag
label(isr_neg12_src)
  li16(r0, 0x4321),
  addi(r5, sp, -2), // r5 points to return address and interrupt enable flag on stack
  lw(r1, r5, 0),
  addi(r1, r1, 2),
  sw(r1, r5, 0),
  reti(), // must restore interrupt enabledness

  // SWI -5 ISR:
  //   ins:
  //     r2 = return address and interrupt enable flag for reti
  //   outs:
  //     r2 = flags upon entry to the ISR
  //     flags: preserved
label(isr_neg5_src)
  addi(sp, sp, -2), // sp points to return address and interrupt enable flag on stack; preserves flags
  sw(r2, sp, 0),    // update return address
  m2f(),            // read flags
  addi(sp, sp, 2),  // preserves flags
  reti(),           // must restore interrupt enabledness

label(isrs_src_end)

#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
