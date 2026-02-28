/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_misc_lib.c -o tst_misc_lib[.exe]
 *  tst_misc_lib[.exe] tst_misc_lib.bin >tst_misc_lib.lst
 *  bin2hex -in tst_misc_lib.bin -out tst_misc_lib.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_misc_lib.c"

#include "asm.h"

#else

#include "hwregs.h"

#define START_SP 0x4000

  /*
   * Set up a usable stack and a data area in one 16KB block (0x80).
   * Data space address range 0x0000 through 0x3FFF falls under mem selector 4.
   */
  li16(r0, START_SP),
  addi(sp, r0, 0),
  li(r1, 0x80),
  li(r0, 4),
  msr(r0, r1),


  li(r0, 3),
  li(r1, 5),
  jal_label(umul16)
  expect_r16(r0, 15),
  expect_r16(r1, 5),


  li16(r0, 0xFF98),
  li16(r1, 0xD431),
  jal_label(umul16w)
  expect_r16(r0, 0xCC18),
  expect_r16(r1, 0xD3DA),


  li16(r0, 60100),
  li16(r1, 300),
  jal_label(udiv16)
  expect_r16(r0, 200),
  expect_r16(r1, 100),


  addi(sp, sp, -8),
  mov(r0, sp),

  li(r1, 123),
  li(r2, 0),
  jal_label(u16toa)
  expect_r16(r1, 123),
  expect_r16(r2, 3),
  jal_label(uart_print_str)

  li(r2, ' '),
  jal_label(u16toa)
  expect_r16(r1, 123),
  expect_r16(r2, 5),
  jal_label(uart_print_str)

  li(r2, '0'),
  jal_label(u16toa)
  expect_r16(r1, 123),
  expect_r16(r2, 5),
  jal_label(uart_print_str)


  li(r1, 0x9F),
  li(r2, 0),
  jal_label(u16toh)
  expect_r16(r1, 0x9F),
  expect_r16(r2, 2),
  jal_label(uart_print_str)

  li(r2, ' '),
  jal_label(u16toh)
  expect_r16(r1, 0x9F),
  expect_r16(r2, 4),
  jal_label(uart_print_str)

  li(r2, '0'),
  jal_label(u16toh)
  expect_r16(r1, 0x9F),
  expect_r16(r2, 4),
  jal_label(uart_print_str)

  jal_label(uart_print_new_line)

  addi(sp, sp, 8),


  li16(r0, 0xA000),
  li16(r1, 0xB111),
  li16(r2, 0xC222),
  li16(r3, 0xD333),
  li16(r4, 0xE444),
  jal_label(uart_dump_regs)


  li16(r0, 0), jal_label(cp2fnt) expect_r16(r0, 0),
  li16(r0, '!'), jal_label(cp2fnt) expect_r16(r0, '!'),
  li16(r0, 'A'), jal_label(cp2fnt) expect_r16(r0, 'A'),
  li16(r0, '~'), jal_label(cp2fnt) expect_r16(r0, '~'),
  li16(r0, 0x00E3), jal_label(cp2fnt) expect_r16(r0, 0x0C6),
  li16(r0, 0x00DF), jal_label(cp2fnt) expect_r16(r0, 0x0E1),
  li16(r0, 0x2026), jal_label(cp2fnt) expect_r16(r0, 0x1F6),
  li16(r0, 0x25CA), jal_label(cp2fnt) expect_r16(r0, 0x1F7),
  li16(r0, 0xFFFD), jal_label(cp2fnt) expect_r16(r0, 0x1FF),
  li16(r0, 0x8000), jal_label(cp2fnt) expect_r16(r0, 0x1FF),
  li16(r0, 0xFFFF), jal_label(cp2fnt) expect_r16(r0, 0x1FF),


  pushi(0x00),
  addi(r3, sp, 0),
  li(r4, 1),
  jal_label(utf8tocp)
  expect_r16(r0, 0),
  expect_r16(r1, 0),
  expect_r16(r2, 1),
  addi(sp, sp, 2),

  pushi16(0x7F),
  addi(r3, sp, 0),
  li(r4, 1),
  jal_label(utf8tocp)
  expect_r16(r0, 0x7F),
  expect_r16(r1, 0),
  expect_r16(r2, 1),
  li(r4, 0),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 0), // insufficient bytes
  addi(sp, sp, 2),

  pushi16(0x80),
  addi(r3, sp, 0),
  li(r4, 1),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 1), // corrupted
  addi(sp, sp, 2),

  pushi16(0x80C2),
  addi(r3, sp, 0),
  li(r4, 2),
  jal_label(utf8tocp)
  expect_r16(r0, 0x80),
  expect_r16(r1, 0),
  expect_r16(r2, 2),
  li(r4, 1),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 1), // insufficient bytes
  sb(r2, sp, 1),
  li(r4, 2),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 2), // corrupted
  li(r2, 0x80),
  sb(r2, sp, 0),
  li(r4, 2),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 1), // corrupted
  addi(sp, sp, 2),

  pushi16(0xBFDF),
  addi(r3, sp, 0),
  li(r4, 2),
  jal_label(utf8tocp)
  expect_r16(r0, 0x7FF),
  expect_r16(r1, 0),
  expect_r16(r2, 2),
  addi(sp, sp, 2),

  pushi16(0x0080),
  pushi16(0xA0E0),
  addi(r3, sp, 0),
  li(r4, 3),
  jal_label(utf8tocp)
  expect_r16(r0, 0x800),
  expect_r16(r1, 0),
  expect_r16(r2, 3),
  li(r4, 2),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 2), // insufficient bytes
  li(r4, 1),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 1), // insufficient bytes
  sb(r2, sp, 2),
  li(r4, 3),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 3), // corrupted
  sb(r2, sp, 1),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 2), // corrupted
  addi(sp, sp, 4),

  pushi16(0x00BF),
  pushi16(0xBFEF),
  addi(r3, sp, 0),
  li(r4, 3),
  jal_label(utf8tocp)
  expect_r16(r0, 0xFFFF),
  expect_r16(r1, 0),
  expect_r16(r2, 3),
  addi(sp, sp, 4),

  pushi16(0x00B0),
  pushi16(0x83EF),
  addi(r3, sp, 0),
  li(r4, 3),
  jal_label(utf8tocp)
  expect_r16(r0, 0xF0F0),
  expect_r16(r1, 0),
  expect_r16(r2, 3),
  addi(sp, sp, 4),

  pushi16(0x8080),
  pushi16(0x90F0),
  addi(r3, sp, 0),
  li(r4, 4),
  jal_label(utf8tocp)
  expect_r16(r0, 0x0000),
  expect_r16(r1, 0x0001),
  expect_r16(r2, 4),
  li(r4, 3),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 3), // insufficient bytes
  li(r4, 2),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 2), // insufficient bytes
  li(r4, 1),
  jal_label(utf8tocp)
  expect_r16(r2, 8 + 1), // insufficient bytes
  sb(r2, sp, 3),
  li(r4, 4),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 4), // corrupted
  sb(r2, sp, 2),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 3), // corrupted
  sb(r2, sp, 1),
  jal_label(utf8tocp)
  expect_r16(r2, 16 + 2), // corrupted
  addi(sp, sp, 4),

  pushi16(0xBFBF),
  pushi16(0x8FF4),
  addi(r3, sp, 0),
  li(r4, 4),
  jal_label(utf8tocp)
  expect_r16(r0, 0xFFFF),
  expect_r16(r1, 0x0010),
  expect_r16(r2, 4),
  addi(sp, sp, 4),

  pushi16(0x80BC),
  pushi16(0x8FF4),
  addi(r3, sp, 0),
  li(r4, 4),
  jal_label(utf8tocp)
  expect_r16(r0, 0xFF00),
  expect_r16(r1, 0x0010),
  expect_r16(r2, 4),
  addi(sp, sp, 4),


  jal_label(msg_end)
  const8x8('P','A','S','S','!','\r','\n','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Go back to the boot loader
  j_abs(0),

#include "inc/umul16.h"
#include "inc/umul16w.h"
#include "inc/udiv16.h"
#include "inc/u16toa.h"
#include "inc/u16toh.h"
#include "inc/uart_dump_regs.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_str.h"
#include "inc/uart_print_pstr.h"
#include "inc/uart_print_new_line.h"
#include "inc/utf8tocp.h"
#include "inc/cp2fntb.h"
//#include "inc/cp2fnth.h"

#endif // #endif of #ifndef JUST_OPS
