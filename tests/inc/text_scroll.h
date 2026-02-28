/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_scroll

// scroll screen up one row
// r0 = character and attribute to fill the bottom row
label(text_scroll)
  addi(sp, sp, -12),
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0), // char & attr

  jal15_label(text_get_effective_rows)
  or(r0, r0), // r0 = rows
  jz_label(text_scroll_end) // not text mode

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_H_DIM),
  mrs(r3, r4), // r3 = columns (80 or 40)

  // Move rows up

  addi(r4, r0, -1), // rows - 1
  sac(r4, r4, 2), // (rows - 1) * 5
  sli(r4, 3), // word_count = (rows - 1) * 40
  cmpi(r3, 40),
  je_label(text_scroll_word_block_40)
  add(r4, r4), // word_count = (rows - 1) * 80
label(text_scroll_word_block_40)
  mov(r2, r3),
  add(r2, r2), // src_ofs
  li(r0, 0), // dst_ofs
  li(r1, 0x80), // dst_block
  li(r3, 0x80), // src_block
  jal15_label(word_block_copy)

  // Fill bottom row
  mov(r0, r4),
  add(r0, r0), // dst_ofs
  mov(r3, r2),
  sri(r3, 1), // word_count
//  li(r1, 0x80), // dst_block already set
  lw(r2, sp, 0), // char & attr
  jal15_label(word_block_set)

label(text_scroll_end)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(12),

#undef MODULE
