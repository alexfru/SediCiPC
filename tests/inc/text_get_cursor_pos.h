/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_get_cursor_pos

// r0 = column
// r1 = row
label(text_get_cursor_pos)
  addi(sp, sp, -6),
  sw(r4, sp, 4),
  sw(r3, sp, 2),
  sw(r2, sp, 0),

  li(r0, 0),
  li(r1, 0),

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_MODE),
  mrs(r3, r4), // bit 15=text=!gfx, bit4...bit0=bits per pixel
  or(r3, r3),
  jns_label(text_get_cursor_pos_done) // not text mode

  addi(r4, r4, VGA_REG_INFO_H_DIM - VGA_REG_INFO_MODE),
  mrs(r3, r4), // columns (80 or 40)

  addi(r4, r4, VGA_REG_BLINKER_H_START - VGA_REG_INFO_H_DIM),
  mrs(r0, r4), // 0 <= x < 640
  sri(r0, 3), // column = x / 8
  cmpi(r3, 40),
  jne_label(text_get_cursor_pos_not40cols)
  sri(r0, 1), // column = x / 16
label(text_get_cursor_pos_not40cols)

  addi(r4, r4, VGA_REG_INFO_V_DIM - VGA_REG_BLINKER_H_START),
  mrs(r2, r4), // rows (30 or 60)

  addi(r4, r4, VGA_REG_BLINKER_V_START - VGA_REG_INFO_V_DIM),
  mrs(r1, r4), // 0 <= y < 480
  sri(r1, 3), // row = y / 8
  cmpi(r2, 30),
  jne_label(text_get_cursor_pos_not30rows)
  sri(r1, 1), // row = y / 16
label(text_get_cursor_pos_not30rows)

label(text_get_cursor_pos_done)
  lw(r2, sp, 0),
  lw(r3, sp, 2),
  lw(r4, sp, 4),
  last(6),

#undef MODULE
