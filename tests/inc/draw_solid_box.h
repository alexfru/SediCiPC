/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE draw_solid_box

// Draws a solid box of a given color in the current graphics mode.
//
// The box must fit on the screen.
// The color must not exceed the maximum for the current graphics mode.
// IOW, no error checking.
//
// ins:
//   r0 = x
//   r1 = y
//   r2 = width
//   r3 = height
//   r4 = color
label(draw_solid_box)
  addi(sp, sp, -24),
//  sw(r?, sp, 22), // temp storage 2
//  sw(r?, sp, 20), // l2 >> log2(pixels per byte)
//  sw(r?, sp, 18), // m3
//  sw(r?, sp, 16), // m1
//  sw(r?, sp, 14), // temp storage 1
//  sw(r?, sp, 12), // color replicated to fill 8 bits
  sw(r5, sp, 10),
  sw(r4, sp, 8), // color
  sw(r3, sp, 6), // height
  sw(r2, sp, 4), // width
  sw(r1, sp, 2), // y
  sw(r0, sp, 0), // x

  or(r2, r2),
  jz8_label(draw_solid_box_done)
  or(r3, r3),
  jz8_label(draw_solid_box_done)

  // Figure out how many partial bytes to update at each line's ends
  // and how many bytes to overwrite completely in between.
  addi(r1, r2, -1),
  add(r1, r0), // r1 = len = x + width - 1
  jal15_label(split_line_helper)
  sw(r2, sp, 20), // l2 in bytes
  sw(r1, sp, 18), // m3
  sw(r0, sp, 16), // m1

  // Load pointer to mode params
  larpc15_label(r5, video_mode_params_dt_ptr)
  lwp(r5, r5),

  // Compute screen address
  // N.B. the screen width in pixels is (5 << sh), where 6 <= sh <= 7,
  // IOW, 320 or 640.
  lw(r0, sp, 0), // x
  lw(r1, sp, 2), // y
  lb(r4, r5, 14), // r4 = sh - log2(pixels per byte)
  lb(r3, r5, 9), // r3 = log2(pixels per byte)
  sl(r1, r4),     // r1 = y * (sh - log2(pixels per byte))
  sac(r1, r1, 2), // r1 = y * width in bytes
  sr(r0, r3),     // r0 = x >> log2(pixels per byte)
  lw(r4, r5, 0), // r4 = address of video buffer
  add(r1, r0),    // r1 = y * width in bytes + (x >> log2(pixels per byte)) = byte offset of pixel
  add(r1, r4), // r1 = byte address of pixel

  // Replicate bits of color to fill 8 bits
  lb(r3, r5, 7), // r3 = bits per pixel
  lw(r2, sp, 8), // r2 = color
  cmpi(r3, 2),
  jlu_label(draw_solid_box_color_rep1bpp)
  je_label(draw_solid_box_color_rep2bpp)
  cmpi(r3, 4),
  je_label(draw_solid_box_color_rep4bpp)
  j_label(draw_solid_box_color_rep8bpp)
label(draw_solid_box_color_rep1bpp)
  sac(r2, r2, 1), // 1 bpp: 2 bits filled
label(draw_solid_box_color_rep2bpp)
  sac(r2, r2, 2), // 1, 2 bpp: 4 bits filled
label(draw_solid_box_color_rep4bpp)
  sac(r2, r2, 4), // 1, 2, 4 bpp: 8 bits filled
label(draw_solid_box_color_rep8bpp)
  sw(r2, sp, 12), // color replicated to fill 8 bits

  lw(r4, r5, 12), // r4 = screen width in bytes

  // Left part, partial byte updates

  lw(r0, sp, 16), // r0 = pixel m1
  or(r0, r0),
  jz_label(draw_solid_box_middle)

  cpl(r0),
  and(r2, r0), // r2 = color only in positions of new pixels
  cpl(r0),

  sw(r1, sp, 22), // preserve address
  sw(r5, sp, 14), // preserve pointer to mode params
  lw(r5, sp, 6), // r5 = height

label(draw_solid_box_left_loop)
  lb(r3, r1, 0), // load byte of pixels
  and(r3, r0), // zero out pixels being replaced by applying m1
  or(r3, r2), // deposit new pixels
  sb(r3, r1, 0), // store byte of pixels back
  add(r1, r4), // advance screen address to next y
  addi(r5, r5, -1),
  jnz_label(draw_solid_box_left_loop)

  lw(r1, sp, 22), // restore address
  lw(r5, sp, 14), // restore pointer to mode params
  addi(r1, r1, 1), // advance address to next byte
  // fallthrough


label(draw_solid_box_middle)
  // Middle part, complete byte updates

  lw(r0, sp, 20), // r0 = l2 in bytes
  or(r0, r0),
  jz_label(draw_solid_box_right)
  mov(r3, r0), // r3 = r0 = l2 in bytes

  lw(r2, sp, 12), // r2 = color replicated to fill 8 bits

  sw(r1, sp, 22), // preserve address
  sw(r5, sp, 14), // preserve pointer to mode params
  lw(r5, sp, 6), // r5 = height

label(draw_solid_box_middle_loop)
  sb(r2, r1, 0), // store byte of pixels
  addi(r1, r1, 1), // advance screen address to x + pixels per byte
  addi(r3, r3, -1),
  jnz_label(draw_solid_box_middle_loop)
  add(r1, r4), // advance screen address to next y
  sub(r1, r0), // unadvance screen address by l2 in bytes
  mov(r3, r0), // r0 = l2 in bytes
  addi(r5, r5, -1),
  jnz_label(draw_solid_box_middle_loop)

  lw(r1, sp, 22), // restore address
  lw(r5, sp, 14), // restore pointer to mode params
  add(r1, r0), // advance address to next byte after l2 pixel bytes
  // fallthrough


label(draw_solid_box_right)
  // Right part, partial byte updates

  lw(r0, sp, 18), // m3
  or(r0, r0),
  jz_label(draw_solid_box_done)

  lw(r2, sp, 12), // r2 = color replicated to fill 8 bits
  cpl(r0),
  and(r2, r0), // r2 = color only in positions of new pixels
  cpl(r0),

  lw(r5, sp, 6), // r5 = height

label(draw_solid_box_right_loop)
  lb(r3, r1, 0), // load byte of pixels
  and(r3, r0), // zero out pixels being replaced by applying m3
  or(r3, r2), // deposit new pixels
  sb(r3, r1, 0), // store byte of pixels back
  add(r1, r4), // advance screen address to next y
  addi(r5, r5, -1),
  jnz_label(draw_solid_box_right_loop)
  // fallthrough


label(draw_solid_box_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(24),

#undef MODULE
