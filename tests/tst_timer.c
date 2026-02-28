/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_timer.c -o tst_timer[.exe]
 *  tst_timer[.exe] tst_timer.bin >tst_timer.lst
 *  bin2hex -in tst_timer.bin -out tst_timer.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_timer.c"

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

  // Mask and clear all IRQs
  li(r2, 0),
  mf2(),
  // "Unclear" timer IRQ
  li16(r2, 1U << (4 + TIMER_IRQ)),
  mf2(),

  // 20 timer interrupts per second
  li16(r0, TIMER_BASE_ADDR + TIMER_REG_COUNT),
  li16(r1, 50000),
  msr(r0, r1),


  // Observe repeating timer interrupt requests...

  jal_label(msg_irq_req_end)
  const8x8('T','i','m','e','r',' ','I','R'),
  const8x8('Q',' ','r','e','q','u','e','s'),
  const8x8('t','s',' ','f','o','r',' ','5'),
  const8x8(' ','s','e','c','o','n','d','s'),
  const8x8('.','.','.','\r','\n','\0','\0','\0'),
label(msg_irq_req_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  li(r4, 5), // 5 seconds
label(main_loop1)

    li(r3, 20), // 20 timer interrupts per second
  label(second_loop1)
      li16(r0, 0x03F0),
      label(wait_for_irq1)
        m2f(),
        mov(r1, r0),
        and(r1, r2), // check for timer IRQ
        jz_label(wait_for_irq1)
      xor(r2, r0),
      mf2(), // clear timer IRQ
      or(r2, r0),
      mf2(), // "unclear" timer IRQ
      addi(r3, r3, -1),
      jnz_label(second_loop1)

    // Output 'R' to UART
    li(r0, 'R'),
    jal_label(uart_print_char)

    addi(r4, r4, -1),
    jnz_label(main_loop1)

  jal_label(uart_print_new_line)


  // Now actually handle timer interrupts in ISR.

  jal_label(msg_irq_isr_end)
  const8x8('T','i','m','e','r',' ','I','R'),
  const8x8('Q',' ','h','a','n','d','l','i'),
  const8x8('n','g',' ','f','o','r',' ','5'),
  const8x8(' ','s','e','c','o','n','d','s'),
  const8x8('.','.','.','\r','\n','\0','\0','\0'),
label(msg_irq_isr_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Make the necessary ISRs accessible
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

  // Unmask and "unclear" timer IRQ
  li16(r2, (1U << (10 + TIMER_IRQ)) | (1U << (4 + TIMER_IRQ))),
  mf2(),

  // Enable interrupts
  ei(),

  li(r4, 5), // 5 seconds
label(main_loop2)

    li(r3, 20), // 20 timer interrupts per second
  label(second_loop2)
      li16(r0, (irq_cnt - isrs_src_start) * 2),
      lw(r1, r0, 0),
      label(wait_irq_cnt_change)
        lw(r2, r0, 0),
        cmp(r2, r1),
        je_label(wait_irq_cnt_change)
      addi(r3, r3, -1),
      jnz_label(second_loop2)

    // Output 'I' to UART
    li(r0, 'I'),
    jal_label(uart_print_char)

    addi(r4, r4, -1),
    jnz_label(main_loop2)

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
  addi(sp, sp, -6), // preserves flags
  sw(r2, sp, 2),
  sw(r0, sp, 0),
  m2f(),

  // Increment irq_cnt
  lw(r0, pc, (irq_cnt - irq_isr0) * 2), label(irq_isr0)
  addi(r0, r0, 1),
  sw(r0, pc, (irq_cnt - irq_isr1) * 2), label(irq_isr1)

  // Clear timer IRQ
  li16(r0, 0x03F0),
  xor(r2, r0),
  mf2(),
  // "Unclear" timer IRQ
  or(r2, r0),
  mf2(),

  lw(r0, sp, 0),
  lw(r2, sp, 2),
  addi(sp, sp, 6),  // preserves flags
  reti(),           // must restore interrupt enabledness

label(irq_cnt)
  const16(0),

label(isrs_src_end)

#include "inc/uart_print_char.h"
#include "inc/uart_print_new_line.h"
#include "inc/uart_print_pstr.h"

#endif // #endif of #ifndef JUST_OPS
