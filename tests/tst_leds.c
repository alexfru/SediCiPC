/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_leds.c -o tst_leds[.exe]
 *  tst_leds[.exe] tst_leds.bin >tst_leds.lst
 *  bin2hex -in tst_leds.bin -out tst_leds.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_leds.c"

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
  const8x8('l',' ','t','u','r','n',' ','a'),
  const8x8('l','l',' ','L','E','D','s',' '),
  const8x8('o','n',' ','o','r',' ','o','f'),
  const8x8('f','.','.','.','\r','\n','\0','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Invert LEDs' state
  li16(r0, LEDS_BASE_ADDR + LEDS_REG_STATE),
  mrs(r1, r0),
  cpl(r1),
  msr(r0, r1),

  // Go back to the boot loader
  j_abs(0),

#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
