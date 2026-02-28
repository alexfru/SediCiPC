/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_get_effective_rows

// r0 = effective screen rows, taking into account VGA_REG_V_LINES
label(text_get_effective_rows)
  addi(sp, sp, -4),
  sw(r4, sp, 2),
  sw(r3, sp, 0),

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_V_DIM),
  mrs(r3, r4), // vertical dimension (30 or 60)
  cmpi(r3, 30),
  je_label(text_get_effective_rows_1)
  li(r0, 0), // return 0 if unexpected vertical dimension
  cmpi(r3, 60),
  jne_label(text_get_effective_rows_done)
label(text_get_effective_rows_1)

  addi(r4, r4, VGA_REG_V_LINES - VGA_REG_INFO_V_DIM),
  mrs(r0, r4), // visible pixel lines
  sri(r0, 3), // visible rows of text, if chars are 8 pixels tall
  cmpi(r3, 60),
  je_label(text_get_effective_rows_2)
  sri(r0, 1), // visible rows of text, if chars are 16 pixels tall
label(text_get_effective_rows_2)

  cmp(r0, r3),
  jlu_label(text_get_effective_rows_done)
  mov(r0, r3), // actual visible rows of text

label(text_get_effective_rows_done)
  lw(r3, sp, 0),
  lw(r4, sp, 2),
  last(4),

#undef MODULE
