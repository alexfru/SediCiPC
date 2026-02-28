/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_random.c -o tst_random[.exe]
 *  tst_random[.exe] tst_random.bin >tst_random.lst
 *  bin2hex -in tst_random.bin -out tst_random.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_random.c"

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

  addi(sp, sp, -6), // space for decimal/hex string on stack


  jal_label(msg_help_end16)
  const8x8('1','0',' ','p','s','e','u','d'),
  const8x8('o','r','a','n','d','o','m',' '),
  const8x8('n','u','m','b','e','r','s',' '),
  const8x8('u','s','i','n','g',' ','1','6'),
  const8x8('-','b','i','t',' ','x','o','r'),
  const8x8('s','h','i','f','t',' ','a','l'),
  const8x8('g','o','r','i','t','h','m',' '),
  const8x8('(','d','e','c',')','\r','\n','\0'),
label(msg_help_end16)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  pushi(1), // initial 16-bit value/seed

  li16(r4, 10),
label(loop16)
  addi(r0, sp, 2), // space for dec string on stack
  lw(r1, sp, 0),
  li(r2, ' '),
  jal_label(u16toa)
  jal_label(uart_print_str)
  jal_label(uart_print_new_line)

  addi(r0, sp, 0),
  jal_label(prng_xorshift16)

  addi(r4, r4, -1),
  jnz_label(loop16)

  addi(sp, sp, 2), // remove value/seed from stack


  jal_label(msg_help_end32)
  const8x8('1','0',' ','p','s','e','u','d'),
  const8x8('o','r','a','n','d','o','m',' '),
  const8x8('n','u','m','b','e','r','s',' '),
  const8x8('u','s','i','n','g',' ','3','2'),
  const8x8('-','b','i','t',' ','x','o','r'),
  const8x8('s','h','i','f','t',' ','a','l'),
  const8x8('g','o','r','i','t','h','m',' '),
  const8x8('(','h','e','x',')','\r','\n','\0'),
label(msg_help_end32)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  pushi(0),
  pushi(1), // initial 32-bit value/seed

  li16(r4, 10),
label(loop32)
  addi(r0, sp, 4), // space for hex string on stack
  lw(r1, sp, 2), // 16 MSBs of value
  li(r2, '0'),
  jal_label(u16toh)
  jal_label(uart_print_str)
  lw(r1, sp, 0), // 16 LSBs of value
  li(r2, '0'),
  jal_label(u16toh)
  jal_label(uart_print_str)
  jal_label(uart_print_new_line)
  addi(r0, sp, 0),
  jal_label(prng_xorshift32)

  addi(r4, r4, -1),
  jnz_label(loop32)

  addi(sp, sp, 4), // remove value/seed from stack


  addi(sp, sp, 6), // remove string buffer from stack

  // Go back to the boot loader
  j_abs(0),

#include "inc/prng_xorshift16.h"
#include "inc/prng_xorshift32.h"
#include "inc/u16toa.h"
#include "inc/u16toh.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_str.h"
#include "inc/uart_print_pstr.h"
#include "inc/uart_print_new_line.h"

#endif // #endif of #ifndef JUST_OPS
