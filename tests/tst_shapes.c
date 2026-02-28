/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_shapes.c -o tst_shapes[.exe]
 *  tst_shapes[.exe] tst_shapes.bin >tst_shapes.lst
 *  bin2hex -in tst_shapes.bin -out tst_shapes.hex -pa 0x209C00 -ep 0x82DC00
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_shapes.c"

#include "asm.h"

#else

#include "hwregs.h"

/*
 * Memory map:
 *
 *         Logical                  Physical                    Logical
 *         program/code             space                       data
 *         space                                                space
 *                                                  
 *    0KB +----------+ sel0=0x00   +-0KB---------+   sel4=?    +-----------+  0KB
 *        | Sys code |------------>|     Sys ROM |        ? <--| Sys data? |
 *        +----------+             +-------------+             +-----------+
 *   16KB +----------+ sel1=?      +-2MB---------+   sel5=0x80 +-----------+ 16KB
 *        |          |--> ?        |   Video RAM |<------------| Video     |
 *   32KB +----------+ sel2=?      +-2MB+16KB----+   sel6=0x81 +-----------+ 32KB
 *        |          |--> ?        |   Video RAM |<------------| Video     |
 *   48KB +----------+             +-2MB+32KB----+   sel7=0x82 +-----------+ 48KB
 *        |          |             |   Video RAM |<------------| Video,    |
 *        |          |------------>|(also app's  |             | App stack |
 *        | App code |             |stack & code)|             |           |
 *   64KB +----------+ sel3=0x82   +-2MB+48KB----+             +-----------+ 64KB
 *
 */

#define VIDEO_BASE 0x4000 // N.B. 320x240x4bpp takes 37.5KB
#define START_CODE 0xDC00
#define GFX_MODE_PARAMS (START_CODE - 16) // 16 bytes
#define START_SP GFX_MODE_PARAMS

  /*
   * Set up a usable stack and make the video memory easily accessible.
   */

  li16(r0, START_SP),
  addi(sp, r0, 0),

  li(r0, 3),
  mrs(r1, r0),
  expect_r16(r1, 0x82),

  li(r0, 4),
  li(r1, 0x00),
  msr(r0, r1),

  li(r0, 5),
  li(r1, 0x80),
  msr(r0, r1),
  li(r0, 6),
  li(r1, 0x81),
  msr(r0, r1),
  li(r0, 7),
  li(r1, 0x82),
  msr(r0, r1),

  jal_label(msg_help_end)
  const8x8('D','e','m','o',' ','o','f',' '),
  const8x8('g','r','a','p','h','i','c','s'),
  const8x8(' ','m','o','d','e','.',' ','U'),
  const8x8('s','e',' ','q',' ','t','o',' '),
  const8x8('q','u','i','t','.','\r','\n','\0'),
label(msg_help_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

#if 0
  li(r0, VGA_MODE_320X240X1BPP),
#endif
#if 0
  li(r0, VGA_MODE_320X240X2BPP_WARM),
#endif
#if 0
  li(r0, VGA_MODE_320X240X2BPP_COOL),
#endif
#if 01
  li(r0, VGA_MODE_320X240X4BPP),
#endif
  li(r1, 0), // clear with black
  li16(r2, VIDEO_BASE),
  li16(r3, GFX_MODE_PARAMS),
  jal_label(set_video_mode)

  pushi(1), // PRNG seed

label(main_loop)
  addi(r0, sp, 0),
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_pixel)
  jal_label(rand_line)
  jal_label(rand_line)
  jal_label(rand_line)
  jal_label(rand_line)
  jal_label(rand_hollow_box)
  jal_label(rand_hollow_box)
  jal_label(rand_solid_box)

  // r0 in = 0 for waiting or 1 for no waiting
  // r0 out = char (or 0xFFFF if unavailable yet)
  li(r0, 1),
  jal_label(uart_get_char)
  cmpi9(r0, 'q'),
  jne_label(main_loop)

  addi(sp, sp, 2), // remove PRNG seeds

  li(r0, VGA_MODE_TEXT80X30),
  li16(r1, 0x0F00), // fill/clear with white space on black
  jal_label(set_video_mode)

  // Go back to the boot loader
  j_abs(0),


// ins:
//   r0 = address of PRNG's seed
label(rand_pixel)
  addi(sp, sp, -8),
  sw(r5, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  jal_label(prng_xorshift16)
  lw(r2, r0, 2-2), // color

  jal_label(prng_xorshift16)
  lw(r1, r0, 2-2),
  andi9(r1, 127),
  addi(r1, r1, 56), // y

  jal_label(prng_xorshift16)
  lw(r0, r0, 2-2),
  andi9(r0, 255),
  addi(r0, r0, 32), // x

  // Load pointer to mode params
  li16(r5, GFX_MODE_PARAMS),

  lw(r5, r5, 6), // colors - 1
  and(r2, r5), // color

  jal_label(set_pixel)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r5, sp, 6),
  last(8),

// ins:
//   r0 = address of PRNG's seed
label(rand_line)
  addi(sp, sp, -12),
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  jal_label(prng_xorshift16)
  lw(r4, r0, 2-2), // color

  jal_label(prng_xorshift16)
  lw(r3, r0, 2-2),
  andi9(r3, 127),
  addi(r3, r3, 56), // y2

  jal_label(prng_xorshift16)
  lw(r2, r0, 2-2),
  andi9(r2, 255),
  addi(r2, r2, 32), // x2

  jal_label(prng_xorshift16)
  lw(r1, r0, 2-2),
  andi9(r1, 127),
  addi(r1, r1, 56), // y1

  jal_label(prng_xorshift16)
  lw(r0, r0, 2-2),
  andi9(r0, 255),
  addi(r0, r0, 32), // x1

  // Load pointer to mode params
  li16(r5, GFX_MODE_PARAMS),

  lw(r5, r5, 6), // colors - 1
  and(r4, r5), // color

  jal_label(draw_line)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(12),

// ins:
//   r0 = address of PRNG's seed
label(rand_solid_box)
  addi(sp, sp, -12),
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  jal_label(prng_xorshift16)
  lw(r4, r0, 2-2), // color

  jal_label(prng_xorshift16)
  lw(r3, r0, 2-2),
  andi9(r3, 63), // height

  jal_label(prng_xorshift16)
  lw(r2, r0, 2-2),
  andi9(r2, 63), // width

  jal_label(prng_xorshift16)
  lw(r1, r0, 2-2),
  andi9(r1, 127),
  addi(r1, r1, 24), // y

  jal_label(prng_xorshift16)
  lw(r0, r0, 2-2),
  andi9(r0, 255), // x

  // Load pointer to mode params
  li16(r5, GFX_MODE_PARAMS),

  lw(r5, r5, 6), // colors - 1
  and(r4, r5), // color

  jal_label(draw_solid_box)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(12),

// ins:
//   r0 = address of PRNG's seed
label(rand_hollow_box)
  addi(sp, sp, -12),
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  jal_label(prng_xorshift16)
  lw(r4, r0, 2-2), // color

  jal_label(prng_xorshift16)
  lw(r3, r0, 2-2),
  andi9(r3, 63), // height

  jal_label(prng_xorshift16)
  lw(r2, r0, 2-2),
  andi9(r2, 63), // width

  jal_label(prng_xorshift16)
  lw(r1, r0, 2-2),
  andi9(r1, 127),
  addi(r1, r1, 24), // y

  jal_label(prng_xorshift16)
  lw(r0, r0, 2-2),
  andi9(r0, 255), // x

  // Load pointer to mode params
  li16(r5, GFX_MODE_PARAMS),

  lw(r5, r5, 6), // colors - 1
  and(r4, r5), // color

  jal_label(draw_hollow_box)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(12),

#include "inc/prng_xorshift16.h"
//#include "inc/u16toa.h"
//#include "inc/u16toh.h"
#include "inc/uart_get_char.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_pstr.h"
//#include "inc/uart_print_str.h"
//#include "inc/uart_print_new_line.h"
//#include "inc/uart_dump_regs.h"
#include "inc/set_video_mode.h"
#include "inc/text_get_effective_rows.h"
#include "inc/text_set_cursor_pos.h"
#include "inc/text_set_cursor_shape.h"
#include "inc/text_clear_screen.h"
#include "inc/word_block_set.h"
#include "inc/split_line_helper.h"
#include "inc/draw_solid_box.h"
#include "inc/draw_hollow_box.h"
#include "inc/set_pixel.h"
#include "inc/draw_line.h"

#endif // #endif of #ifndef JUST_OPS
