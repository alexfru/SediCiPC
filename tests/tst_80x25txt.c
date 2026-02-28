/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_80x25txt.c -o tst_80x25txt[.exe]
 *  tst_80x25txt[.exe] tst_80x25txt.bin >tst_80x25txt.lst
 *  bin2hex -in tst_80x25txt.bin -out tst_80x25txt.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_80x25txt.c"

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

  jal_label(msg_end)
  const8x8('S','e','t','s',' ','u','p',' '),
  const8x8('8','0','x','2','5',' ','t','e'),
  const8x8('x','t',' ','m','o','d','e','.'),
  const8x4('\r','\n','\0','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  li(r0, VGA_MODE_TEXT80X30),
  li16(r1, 0x0F00), // fill/clear with white space on black
  jal_label(set_video_mode)

  li16(r1, VGA_BASE_ADDR + VGA_REG_V_LINES),
  li16(r0, 400),
  msr(r1, r0), // set 400 visible lines (400/16=25 rows of text)

  j_abs(0), // go back to the boot loader

#include "inc/set_video_mode.h"
#include "inc/text_get_effective_rows.h"
#include "inc/text_set_cursor_pos.h"
#include "inc/text_set_cursor_shape.h"
#include "inc/text_clear_screen.h"
#include "inc/word_block_set.h"
#include "inc/split_line_helper.h"
#include "inc/draw_solid_box.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
