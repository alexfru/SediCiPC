/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_palette.c -o tst_palette[.exe]
 *  tst_palette[.exe] tst_palette.bin >tst_palette.lst
 *  bin2hex -in tst_palette.bin -out tst_palette.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_palette.c"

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
  const8x8('l',' ','i','n','v','e','r','t'),
  const8x8(' ','e','a','c','h',' ','R',','),
  const8x8(' ','G',',',' ','a','n','d',' '),
  const8x8('B',' ','i','n',' ','p','a','l'),
  const8x8('e','t','t','e','.','\r','\n','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Invert each R, G and B in the 16-color palette.
  li16(r0, VGA_BASE_ADDR + VGA_REG_PALETTE0),
  li(r1, 16),
label(pal_loop)
    mrs(r2, r0),
    cpl(r2),
    msr(r0, r2),
    addi(r0, r0, 1),
    addi(r1, r1, -1),
    jnz_label(pal_loop)

  // Go back to the boot loader
  j_abs(0),

#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
