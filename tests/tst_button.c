/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_button.c -o tst_button[.exe]
 *  tst_button[.exe] tst_button.bin >tst_button.lst
 *  bin2hex -in tst_button.bin -out tst_button.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_button.c"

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
  const8x8('P','r','e','s','s',' ','a','n'),
  const8x8('d',' ','r','e','l','e','a','s'),
  const8x8('e',' ','p','u','s','h','-','b'),
  const8x8('u','t','t','o','n',' ','S','2'),
  const8x8(' ','(','T','a','n','g',' ','N'),
  const8x8('a','n','o',' ','2','0','K',')'),
  const8x8(' ','3',' ','t','i','m','e','s'),
  const8x8('.','.','.','\r','\n','\0','\0','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Make the IRQ ISR able to call uart_print_char
  larpc15_label(r0, uart_print_char)
  larpc15_label(r1, addr_uart_print_char)
  swp(r0, r1),

  // Make the ISR accessible by copying it to where it belongs
  li(r0, 0),
  li(r1, 0x80),
  msr(r0, r1), // code selector 0 (which covers PC range 0x0000 to 0x3FFF)
               // points to the same 16-KB memory block 0x80
  addi(r1, pc, 0),
label(isrs_src_start_base)
  // r1 = source addr in code space:
  addi16(r1, (isrs_src_start - isrs_src_start_base) * 2),
  li(r2, 0), // r2 = dest addr in data space
  li(r3, isrs_src_end - isrs_src_start),
label(copy_isrs)
    lwp(r0, r1),
    sw(r0, r2, 0),
    addi(r1, r1, 2),
    addi(r2, r2, 2),
    addi(r3, r3, -1),
    jnz_label(copy_isrs)

  // Mask and clear all IRQs
  li(r2, 0),
  mf2(),
  // Unmask and "unclear" button IRQ
  li16(r2, (1U << (10 + BUTTONS_IRQ)) | (1U << (4 + BUTTONS_IRQ))),
  mf2(),

  // Enable interrupts
  ei(),

label(wait_loop)
    li16(r0, (irq_cnt - isrs_src_start) * 2),
    lw(r1, r0, 0),
    cmpi(r1, 3 * 2),
    jlu_label(wait_loop) // wait until 3 pairs of key presses and releases

  // Disable interrupts
  di(),

  // Mask and clear all IRQs
  li(r2, 0),
  mf2(),

  jal_label(uart_print_new_line)


  // Go back to the boot loader
  li(r0, 0),
  li(r1, 0),
  msr(r0, r1), // code selector 0 (which covers PC range 0x0000 to 0x3FFF)
               // points to the same 16-KB ROM block 0x00
  j_abs(0),


label(isrs_src_start)
  // N.B. all of the code from here on is PC-relative and
  // should just work when copied to address 0 in program space.

  reti(), // 00
  reti(), // 02
  reti(), // 04
  reti(), // 06
  reti(), // 08
  reti(), // 0A
  reti(), // 0C
  reti(), // 0E
  reti(), // 10
  reti(), // 12
  reti(), // 14
  reti(), // 16
  reti(), // 18
  reti(), // 1A
  reti(), // 1C
  reti(), // 1E
  reti(), // 20
  reti(), // 22
  reti(), // 24
  reti(), // 26
  reti(), // 28
  reti(), // 2A
  reti(), // 2C
  reti(), // 2E
  reti(), // 30
  reti(), // 32
  reti(), // 34
  reti(), // 36
  reti(), // 38
  reti(), // 3A
  reti(), // 3C

  // Common IRQ ISR at 0x3E:
label(irq_isr)
  addi(sp, sp, -10), // preserves flags
  sw(r5, sp, 6),
  sw(r2, sp, 4),
  sw(r0, sp, 2),
  m2f(),

  // Clear button IRQ
  li16(r0, 0x03F0),
  xor(r2, r0),
  mf2(),
  // "Unclear" button IRQ
  or(r2, r0),
  mf2(),
  // Save flags
  sw(r2, sp, 0),

  // Increment irq_cnt
  lw(r0, pc, (irq_cnt - irq_isr0) * 2), label(irq_isr0)
  addi(r0, r0, 1),
  sw(r0, pc, (irq_cnt - irq_isr1) * 2), label(irq_isr1)

  // Get and print button state
  li16(r2, BUTTONS_BASE_ADDR + BUTTONS_REG_STATE),
  mrs(r0, r2),

  andi(r0, 1),
  addi(r0, r0, '0'),
  // Simple `jal_label(uart_print_char)` won't work here
  // because the ISR executes not here but after being
  // copied to a different location.
  lw(r5, pc, (addr_uart_print_char - anchor) * 2), label(anchor)
  addi(pc, r5, 1), // jump and link

  // Restore flags
  lw(r2, sp, 0),
  mf2(),

  lw(r0, sp, 2),
  lw(r2, sp, 4),
  lw(r5, sp, 6),
  addi(sp, sp, 10), // preserves flags
  reti(),           // must restore interrupt enabledness

label(irq_cnt)
  const16(0),

label(addr_uart_print_char)
  const16(0),

label(isrs_src_end)

#include "inc/uart_print_char.h"
#include "inc/uart_print_new_line.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
