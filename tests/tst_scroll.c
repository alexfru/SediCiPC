/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_scroll.c -o tst_scroll[.exe]
 *  tst_scroll[.exe] tst_scroll.bin >tst_scroll.lst
 *  bin2hex -in tst_scroll.bin -out tst_scroll.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_scroll.c"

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
  const8x8('T','h','i','s',' ','w','i','l'),
  const8x8('l',' ','s','c','r','o','l','l'),
  const8x8(' ','s','c','r','e','e','n',' '),
  const8x8('u','p',' ','o','n','e',' ','l'),
  const8x8('i','n','e','.','\r','\n','\0','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  li16(r0, '.' + 0x1E00), // yellow . on blue
  jal_label(text_scroll)

  // Go back to the boot loader
  j_abs(0),

#include "inc/text_scroll.h"
#include "inc/text_get_effective_rows.h"
#include "inc/word_block_copy.h"
#include "inc/word_block_set.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
