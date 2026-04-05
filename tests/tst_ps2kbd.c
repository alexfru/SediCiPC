/*
  Copyright (c) 2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_ps2kbd.c -o tst_ps2kbd[.exe]
 *  tst_ps2kbd[.exe] tst_ps2kbd.bin >tst_ps2kbd.lst
 *  bin2hex -in tst_ps2kbd.bin -out tst_ps2kbd.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_ps2kbd.c"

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
  const8x8('l',' ','r','e','a','d',' ','P'),
  const8x8('S','/','2',' ','k','e','y','b'),
  const8x8('o','a','r','d',' ','s','c','a'),
  const8x8('n',' ','c','o','d','e','s','.'),
  const8x8(' ','U','s','e',' ','q',' ','('),
  const8x8('U','A','R','T',')',' ','t','o'),
  const8x8(' ','q','u','i','t','.','.','.'),
  const8x4('\r','\n','\0','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

label(main_loop)

  li16(r4, PS2_KBD_BASE_ADDR + PS2_KBD_REG_STATUS), // PS/2 keyboard status reg addr, r-o: bit0=rx_valid

label(kbd_get_char_wait_rx_valid)
  // r0 in = 0 for waiting or 1 for no waiting
  // r0 out = char (or 0xFFFF if unavailable yet)
  li(r0, 1),
  jal_label(uart_get_char)
  cmpi9(r0, 'q'),
  je_label(end)

  mrs(r3, r4), // read PS/2 keyboard status
  andi(r3, 1), // check rx_valid
  jz_label(kbd_get_char_wait_rx_valid)
  addi(r4, r4, PS2_KBD_REG_DATA - PS2_KBD_REG_STATUS), // PS/2 keyboard data reg addr, r-o
  mrs(r3, r4), // get char from PS/2 keyboard

  addi(sp, sp, -6),
  mov(r1, r3),
  mov(r0, sp),
  li(r2, '0'),
  jal_label(u16toh)
  addi(r0, r0, 2),
  jal_label(uart_print_str)
  li(r0, ' '),
  jal_label(uart_print_char)
  addi(sp, sp, 6),

  j_label(main_loop)
label(end)

  // Go back to the boot loader
  j_abs(0),

#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"
#include "inc/u16toh.h"
#include "inc/uart_print_str.h"
#include "inc/uart_print_new_line.h"
#include "inc/uart_get_char.h"

#endif // #endif of #ifndef JUST_OPS
