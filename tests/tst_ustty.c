/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_ustty.c -o tst_ustty[.exe]
 *  tst_ustty[.exe] tst_ustty.bin >tst_ustty.lst
 *  bin2hex -in tst_ustty.bin -out tst_ustty.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_ustty.c"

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
  const8x8('T','y','p','e',' ','o','r',' '),
  const8x8('p','a','s','t','e',' ','t','e'),
  const8x8('x','t',' ','(','U','T','F','-'),
  const8x8('8',')',' ','o','v','e','r',' '),
  const8x8('U','A','R','T',' ','a','n','d'),
  const8x8(' ','s','e','e',' ','i','t',' '),
  const8x8('d','i','s','p','l','a','y','e'),
  const8x8('d',' ','o','n',' ','s','c','r'),
  const8x8('e','e','n','.','\r','\n','U','s'),
  const8x8('e',' ','E','S','C',' ','t','o'),
  const8x8(' ','q','u','i','t','.','\r','\n'),
  const8('\0'),
label(msg_help_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Cursor to top left corner
  li(r0, 0),
  li(r1, 0),
  jal_label(text_set_cursor_pos)

  li(r0, 2), // Block cursor shape
  jal_label(text_set_cursor_shape)

  // Clear screen
  li16(r0, 0x0F00), // white on black
  jal_label(text_clear_screen)

  // Echo from UART to screen

  pushi(0), // last code point
  li(r4, 1), // cursor shape

label(echo_loop)

    li(r0, 0), // blocking/waiting call
#if 0
    jal_label(uart_get_char)
#else
    jal_label(uart_get_cp) // get code point from UTF8 bytes
    or(r1, r1),
    jz_label(is_ucs2)
    li(r0, 0xFFFD), // any code point not fitting in 16 bits forced to 0xFFFD
label(is_ucs2)
#endif

    lw(r1, sp, 0), // last code point
    sw(r0, sp, 0), // new code point

    cmpi(r0, 0x1B), // ESC
    jne_label(echo_not_done)

    li16(r4, 10000),
label(echo_wait_for_byte_after_ESC)
    li(r0, 1), // non-waiting call
    jal_label(uart_get_char)

    cmpi(r0, -1),
    jne_label(echo_not_done) // dump the byte following ESC
    addi(r4, r4, -1),
    jz_label(echo_done) // ESC not shortly followed by another byte
    j_label(echo_wait_for_byte_after_ESC)

label(echo_not_done)

    // Map DEL onto BS
    cmpi9(r0, 0x7F), // DEL
    jne_label(echo_del2bs)
    li(r0, '\b'), // BS
    sw(r0, sp, 0), // make it look like it's been ctrl code all along
label(echo_del2bs)

    // Ignore LF preceded by CR
    cmpi(r0, '\n'), // LF
    jne_label(echo_ignore_lf)
    cmpi(r1, '\r'), // Enter/CR
    je_label(echo_loop)
label(echo_ignore_lf)

    // Map CR onto LF (LF implies CR in text_print_char)
    cmpi(r0, '\r'), // Enter/CR
    jne_label(echo_cr2lf)
    li(r0, '\n'), // LF
label(echo_cr2lf)

    cmpi(r0, 32),
    jlu_label(echo_2)
    jal_label(cp2fnt)
    addu(r0, 0x7F << 1),
    andi16(r0, 0x80FF),
label(echo_2)

    ori16(r0, 0x0F00), // white on black
    lw(r1, sp, 0), // take a look at code point again...
    cmpi(r1, 32), // was it a ctrl code?
#if 01
    li(r1, 0), // yes, translate ctrl codes, e.g. '\b', '\n', and scroll if needed
#else
    li(r1, 2), // yes, translate ctrl codes, e.g. '\b', '\n', and don't scroll
#endif
    jlu_label(echo_translation)
    li(r1, 1), // no (despite font index being < 32), don't translate ctrl code
label(echo_translation)
    jal_label(text_print_char)

    j_label(echo_loop)

label(echo_done)

  pop(r0),

  li(r0, 1), // Normal cursor shape (underbar)
  jal_label(text_set_cursor_shape)

  // Go back to the boot loader
  j_abs(0),

#include "inc/text_print_char.h"
#include "inc/text_set_cursor_shape.h"
#include "inc/text_get_cursor_pos.h"
#include "inc/text_set_cursor_pos.h"
#include "inc/text_get_effective_rows.h"
#include "inc/text_clear_screen.h"
#include "inc/text_scroll.h"
#include "inc/word_block_copy.h"
#include "inc/word_block_set.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"
#include "inc/uart_get_char.h"
#include "inc/uart_get_cp.h"
#include "inc/utf8tocp.h"
#include "inc/cp2fntb.h"

#endif // #endif of #ifndef JUST_OPS
