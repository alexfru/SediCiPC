/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_set_cursor_pos

// r0 = column
// r1 = row
label(text_set_cursor_pos)
  addi(sp, sp, -10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_MODE),
  mrs(r3, r4), // bit 15=text=!gfx, bit4...bit0=bits per pixel
  or(r3, r3),
  jns_label(text_set_cursor_pos_done) // not text mode


  addi(r4, r4, VGA_REG_INFO_H_DIM - VGA_REG_INFO_MODE),
  mrs(r3, r4), // columns (80 or 40)

  sli(r0, 3), // new_x = column * 8
  li(r1, 7), // mask = 7
  cmpi(r3, 40),
  jne_label(text_set_cursor_pos_not40cols)
  add(r0, r0), // new_x = column * 16
  xori(r1, 8), // mask = 15
label(text_set_cursor_pos_not40cols)

  // Update horizontal coordinates, preserving shape
  // (assuming cursor is wholly contained in a single char cell)
  addi(r4, r4, VGA_REG_BLINKER_H_START - VGA_REG_INFO_H_DIM),
  mrs(r2, r4), // 0 <= old_x_start < 640
  and(r2, r1),
  or(r2, r0),
  msr(r4, r2),
  addi(r4, r4, VGA_REG_BLINKER_H_STOP - VGA_REG_BLINKER_H_START),
  mrs(r2, r4), // 0 <= old_x_stop < 640
  and(r2, r1),
  or(r2, r0),
  msr(r4, r2),


  addi(r4, r4, VGA_REG_INFO_V_DIM - VGA_REG_BLINKER_H_STOP),
  mrs(r3, r4), // rows (30 or 60)

  lw(r0, sp, 2), // row
  sli(r0, 3), // new_y = row * 8
  li(r1, 7), // mask = 7
  cmpi(r3, 30),
  jne_label(text_set_cursor_pos_not30rows)
  add(r0, r0), // new_y = row * 16
  xori(r1, 8), // mask = 15
label(text_set_cursor_pos_not30rows)

  // Update vertical coordinates, preserving shape
  // (assuming cursor is wholly contained in a single char cell)
  addi(r4, r4, VGA_REG_BLINKER_V_START - VGA_REG_INFO_V_DIM),
  mrs(r2, r4), // 0 <= old_y_start < 480
  and(r2, r1),
  or(r2, r0),
  msr(r4, r2),
  addi(r4, r4, VGA_REG_BLINKER_V_STOP - VGA_REG_BLINKER_V_START),
  mrs(r2, r4), // 0 <= old_y_stop < 480
  and(r2, r1),
  or(r2, r0),
  msr(r4, r2),

label(text_set_cursor_pos_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  last(10),

#undef MODULE
