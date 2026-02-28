/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE draw_hollow_box

// Draws a hollow box of a given color in the current graphics mode.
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
label(draw_hollow_box)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r3, sp, 6), // height
  sw(r2, sp, 4), // width
  sw(r1, sp, 2), // y
  sw(r0, sp, 0), // x

  or(r2, r2),
  jz_label(draw_hollow_box_done)
  or(r3, r3),
  jz_label(draw_hollow_box_done)

  // draw_solid_box(x, y, width, 1, color)
  li(r3, 1),
  jal15_label(draw_solid_box)

  // draw_solid_box(x, y + height - 1, width, 1, color)
  lw(r5, sp, 6), // height
  add(r1, r5),
  addi(r1, r1, -1), // y + height - 1
  jal15_label(draw_solid_box)

  // draw_solid_box(x, y, 1, height, color)
  lw(r1, sp, 2), // y
  li(r2, 1),
  lw(r3, sp, 6), // height
  jal15_label(draw_solid_box)

  // draw_solid_box(x + width - 1, y, 1, height, color)
  lw(r5, sp, 4), // width
  add(r0, r5),
  addi(r0, r0, -1), // x + width - 1
  jal15_label(draw_solid_box)

label(draw_hollow_box_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r5, sp, 8),
  last(10),

#undef MODULE
