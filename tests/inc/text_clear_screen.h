/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_clear_screen

// r0 = character and attribute to fill the screen with
// doesn't move the cursor nor changes its shape
label(text_clear_screen)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0), // char & attr

  jal15_label(text_get_effective_rows)
  or(r0, r0), // r0 = rows
  jz_label(text_clear_screen_end) // not text mode

  li16(r3, VGA_BASE_ADDR + VGA_REG_INFO_H_DIM),
  mrs(r1, r3), // r1 = columns (80 or 40)

  mov(r3, r0),
  sac(r3, r3, 2), // rows * 5
  sli(r3, 3), // word_count = rows * 40
  cmpi(r1, 40),
  je_label(text_clear_screen_40)
  add(r3, r3), // word_count = rows * 80
label(text_clear_screen_40)

  li(r0, 0), // dst_ofs
  li(r1, 0x80), // dst_block
  lw(r2, sp, 0), // char & attr
  jal15_label(word_block_set)

label(text_clear_screen_end)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r5, sp, 8),
  last(10),

#undef MODULE
