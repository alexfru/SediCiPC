/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_info.c -o tst_info[.exe]
 *  tst_info[.exe] tst_info.bin >tst_info.lst
 *  bin2hex -in tst_info.bin -out tst_info.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_info.c"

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

  // System RAM size

  larpc15_label(r0, msg_sys_ram_colon_space)
  jal_label(uart_print_pstr)

  li16(r0, SYSINFO_BASE_ADDR + SYSINFO_REG_RAM_SIZE),
  mrs(r1, r0),
  addi(sp, sp, -8),
  mov(r0, sp),
  li(r2, 0),
  jal_label(u16toa)
  jal_label(uart_print_str)
  addi(sp, sp, 8),

  larpc15_label(r0, msg_kb_new_line)
  jal_label(uart_print_pstr)


  // Video modes' information

  larpc15_label(r0, msg_video_modes_colon_new_line)
  jal_label(uart_print_pstr)

  // Save current video mode
  li16(r4, VGA_BASE_ADDR + VGA_REG_MODE),
  mrs(r5, r4),
  push(r5),

  li(r3, 0), // new mode = 0
  // Cycle through all modes and get their information
label(video_mode_loop)
  li16(r4, VGA_BASE_ADDR + VGA_REG_MODE_CNT),
  mrs(r5, r4),
  cmp(r3, r5),
  jgeu11_label(video_mode_end_loop)

  // Set new mode
  addi(r4, r4, VGA_REG_MODE - VGA_REG_MODE_CNT),
  msr(r4, r3),

  // And print its number
  addi(sp, sp, -8),
  mov(r0, sp),
  mov(r1, r3),
  li(r2, ' '),
  jal_label(u16toa)
  jal_label(uart_print_str)
  addi(sp, sp, 8),
  jal_label(uart_print_space)

  // Get mode info
  addi(r4, r4, VGA_REG_INFO_MODE - VGA_REG_MODE),
  mrs(r1, r4), // bit 15=text=!gfx, bit4...bit0=bits per pixel
  push(r1), // push info, we'll need it again

  // Print "text " or "graphics "
  larpc15_label(r0, msg_text_space)
  or(r1, r1),
  js_label(mode_is_text)
  larpc15_label(r0, msg_gfx_space)
label(mode_is_text)
  jal_label(uart_print_pstr)

  // Print horizontal and vertical dimensions
  addi(sp, sp, -8),
  addi(r4, r4, VGA_REG_INFO_H_DIM - VGA_REG_INFO_MODE),
  mrs(r1, r4), // horizontal dimension
  mov(r0, sp),
  li(r2, 0),
  jal_label(u16toa)
  jal_label(uart_print_str)
  larpc15_label(r0, msg_space_x_space)
  jal_label(uart_print_pstr)
  addi(r4, r4, VGA_REG_INFO_V_DIM - VGA_REG_INFO_H_DIM),
  mov(r0, sp),
  mrs(r1, r4), // vertical dimension
  li(r2, 0),
  jal_label(u16toa)
  jal_label(uart_print_str)
  addi(sp, sp, 8),

  // Print color depth
  pop(r1), // pop info
  or(r1, r1),
  js_label(mode_is_text2)
  push(r1), // push info, we'll need it again
  larpc15_label(r0, msg_space_x_space)
  jal_label(uart_print_pstr)
  andi(r1, 0x1F),
  addi(sp, sp, -8),
  mov(r0, sp),
  li(r2, 0),
  jal_label(u16toa)
  jal_label(uart_print_str)
  addi(sp, sp, 8),
  larpc15_label(r0, msg_bpp)
  jal_label(uart_print_pstr)

  // Print pixel to palette mapping for 1BPP and 2BPP modes
  pop(r1), // pop info
  andi(r1, 0x1F), // bits per pixel
  cmpi(r1, 2),
  jgu_label(pix2pal_end)
  larpc15_label(r0, msg_space_lparen_pal_idx_space)
  jal_label(uart_print_pstr)
  addi(r4, r4, VGA_REG_INFO_PIX2PAL - VGA_REG_INFO_V_DIM),
  mrs(r5, r4), // pixel to palette mapping
  li(r4, 1),
  sl(r4, r1), // number of colors
  mov(r1, r5),
label(pix2pal_loop)
  push(r1),
  andi(r1, 0xF),
  addi(sp, sp, -8),
  mov(r0, sp),
  li(r2, 0),
  jal_label(u16toa)
  jal_label(uart_print_str)
  addi(sp, sp, 8),
  larpc15_label(r0, msg_space)
  jal_label(uart_print_pstr)
  pop(r1),
  rli(r1, -4),
  addi(r4, r4, -1),
  jnz_label(pix2pal_loop)
  larpc15_label(r0, msg_rparen)
  jal_label(uart_print_pstr)
label(pix2pal_end)

label(mode_is_text2)
  jal_label(uart_print_new_line)
  addi(r3, r3, 1), // new mode += 1
  j_label(video_mode_loop)

label(video_mode_end_loop)
  // Restore original video mode
  pop(r5),
  li16(r4, VGA_BASE_ADDR + VGA_REG_MODE),
  msr(r4, r5),


  // Go back to the boot loader
  j_abs(0),


label(msg_sys_ram_colon_space)
  const8x8('S','y','s','t','e','m',' ','R'),
  const8x8('A','M',':',' ','\0','\0','\0','\0'),
label(msg_kb_new_line)
  const8x8(' ','K','B','\r','\n','\0','\0','\0'),
label(msg_video_modes_colon_new_line)
  const8x8('V','i','d','e','o',' ','m','o'),
  const8x8('d','e','s',':','\r','\n','\0','\0'),
label(msg_text_space)
  const8x8('t','e','x','t',' ','\0','\0','\0'),
label(msg_gfx_space)
  const8x8('g','r','a','p','h','i','c','s'),
  // fall through
label(msg_space)
  const8x2(' ','\0'),
label(msg_space_x_space)
  const8x4(' ','x',' ','\0'),
label(msg_bpp)
  const8x4('B','P','P','\0'),
label(msg_space_lparen_pal_idx_space)
  const8x8(' ','(',' ','p','a','l',' ','i'),
  const8x8('n','d','i','c','e','s',':',' '),
  const16('\0'),
label(msg_rparen)
  const8x2(')','\0'),

#include "inc/uart_print_char.h"
#include "inc/uart_print_space.h"
#include "inc/uart_print_new_line.h"
#include "inc/uart_print_pstr.h"
#include "inc/uart_print_str.h"
#include "inc/u16toa.h"

#endif // #endif of #ifndef JUST_OPS
