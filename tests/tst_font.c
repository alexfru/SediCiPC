/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_font.c -o tst_font[.exe]
 *  tst_font[.exe] tst_font.bin >tst_font.lst
 *  bin2hex -in tst_font.bin -out tst_font.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_font.c"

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

  jal_label(msg_help_end)
  const8x8('D','e','m','o',' ','o','f',' '),
  const8x8('f','o','n','t',' ','i','n',' '),
  const8x8('t','e','x','t',' ','m','o','d'),
  const8x8('e','.',' ','\r','\n','\0','\0','\0'),
label(msg_help_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

#if 0
  li16(r4, VGA_BASE_ADDR + VGA_REG_MODE),
  mrs(r0, r4),
  li16(r4, VGA_BASE_ADDR + VGA_REG_V_LINES),
  mrs(r1, r4),
  li16(r4, VGA_BASE_ADDR + VGA_REG_BLINKER_H_START),
  mrs(r2, r4),
  li16(r4, VGA_BASE_ADDR + VGA_REG_BLINKER_V_START),
  mrs(r3, r4),
  jal_label(uart_dump_regs)
  li16(r4, VGA_BASE_ADDR + VGA_REG_BLINKER_H_STOP),
  mrs(r0, r4),
  li16(r4, VGA_BASE_ADDR + VGA_REG_BLINKER_V_STOP),
  mrs(r1, r4),
  li16(r4, VGA_BASE_ADDR + VGA_REG_BLINKER_COLOR),
  mrs(r2, r4),
  li16(r4, VGA_BASE_ADDR + VGA_REG_MODE_CNT),
  mrs(r3, r4),
  jal_label(uart_dump_regs)
#endif

  li16(r0, 0x0F0A), // new line, white on black
  li(r1, 0), // translation and scrolling OK
  jal_label(text_print_char)

  li(r0, 0), // r0 = code
  larpc_label(r4, attrs_and_font_idx) // r4 = attrs_and_font_idx

  // The nested loops should print all 512 characters of the font
  // in the current text mode in 16 rows and 32 columns.

  li(r3, 16),

label(loop16)
    li(r2, 32),

label(loop32)
      zxtb(r0),
      push(r0),
      lwp(r1, r4),
      or(r0, r1),
      li(r1, 3), // translation and scrolling not OK
      jal_label(text_print_char)
      pop(r0),
      addi(r0, r0, 1),
      addi(r2, r2, -1),
      jnz_label(loop32)

    push(r0),
    li16(r0, 0x0F0A), // new line, white on black
    li(r1, 0), // translation and scrolling OK
    jal_label(text_print_char)
    pop(r0),

    addi(r4, r4, 2),
    addi(r3, r3, -1),
    jnz_label(loop16)

  li16(r0, 0x0F20), // space, white on black
  li(r1, 0), // translation and scrolling OK
  jal_label(text_print_char)

  li16(r0, 0x0F08), // backspace/del, white on black
  li(r1, 0), // translation and scrolling OK
  jal_label(text_print_char)

//  j(-1), // endless loop
  j_abs(0), // go back to the boot loader


label(attrs_and_font_idx)
  const16x4(0x0600, 0x0700, 0x0A00, 0x0B00),
  const16x4(0x0E00, 0x0F00, 0x1700, 0x1E00),
  const16x4(0x9F00, 0xCE00, 0xCF00, 0xDF00),
  const16x4(0xE000, 0xF000, 0xF100, 0xF900),

#include "inc/text_print_char.h"
#include "inc/text_get_cursor_pos.h"
#include "inc/text_set_cursor_pos.h"
#include "inc/text_get_effective_rows.h"
#include "inc/text_scroll.h"
#include "inc/word_block_copy.h"
#include "inc/word_block_set.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
