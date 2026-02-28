/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_set_cursor_shape

// r0 is shape:
//   0 - hide
//   1 - underbar
//   2 - block
label(text_set_cursor_shape)
  addi(sp, sp, -10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0), // shape

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_MODE),
  mrs(r3, r4), // bit 15=text=!gfx, bit4...bit0=bits per pixel
  or(r3, r3),
  jns_label(text_set_cursor_shape_done) // not text mode


  addi(r4, r4, VGA_REG_INFO_H_DIM - VGA_REG_INFO_MODE),
  mrs(r3, r4), // columns (80 or 40)

  li(r1, 7), // mask = 7
  cmpi(r3, 40),
  jne_label(text_set_cursor_shape_not40cols)
  ori(r1, 8), // mask = 15
label(text_set_cursor_shape_not40cols)

  // Update horizontal coordinates
  addi(r4, r4, VGA_REG_BLINKER_H_START - VGA_REG_INFO_H_DIM),
  mrs(r0, r4),
  or(r0, r1),
  xor(r0, r1), // 0
  msr(r4, r0),
  addi(r4, r4, VGA_REG_BLINKER_H_STOP - VGA_REG_BLINKER_H_START),
  mrs(r0, r4),
  or(r0, r1), // 7 or 15
  msr(r4, r0),


  addi(r4, r4, VGA_REG_INFO_V_DIM - VGA_REG_BLINKER_H_STOP),
  mrs(r3, r4), // rows (30 or 60)

  li(r1, 7), // mask = 7
  mov(r2, r1), // 7
  cmpi(r3, 30),
  jne_label(text_set_cursor_shape_not30rows)
  ori(r1, 8), // mask = 15
  addi(r2, r1, -1), // 14
label(text_set_cursor_shape_not30rows)

  mov(r3, r1),

/*
              r2     r3
  underbar: 7(14), 7(15)
  block:      0,     7(15)
  hidden:     7(14), 0
*/

  lw(r0, sp, 0), // shape
  cmpi(r0, 1), // underbar
  je_label(text_set_cursor_shape_upd)

  cmpi(r0, 2), // block
  jne_label(text_set_cursor_shape_hide)
  li(r2, 0),
  j_label(text_set_cursor_shape_upd)

label(text_set_cursor_shape_hide)

  li(r3, 0),

label(text_set_cursor_shape_upd)

  // Update vertical coordinates
  addi(r4, r4, VGA_REG_BLINKER_V_START - VGA_REG_INFO_V_DIM),
  mrs(r0, r4),
  or(r0, r1),
  xor(r0, r1),
  or(r0, r2),
  msr(r4, r0),
  addi(r4, r4, VGA_REG_BLINKER_V_STOP - VGA_REG_BLINKER_V_START),
  mrs(r0, r4),
  or(r0, r1),
  xor(r0, r1),
  or(r0, r3),
  msr(r4, r0),

label(text_set_cursor_shape_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  last(10),

#undef MODULE
