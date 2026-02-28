/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE text_print_char

// r0 = character and attribute
// (btw, scrolling uses this same attribute when filling the bottom row)
// r1 = bit 1=don't scroll, bit 0=don't translate ctrl codes
// (currently translated: '\b', '\n', '\r' ('\n' implies '\r'))
label(text_print_char)
  addi(sp, sp, -20),
//  sw(r?, sp, 18), // rows
//  sw(r?, sp, 16), // columns
//  sw(r?, sp, 14), // row
//  sw(r?, sp, 12), // column
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2), // ctrl
  sw(r0, sp, 0), // char & attr

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_H_DIM),
  mrs(r3, r4), // r3 = columns (80 or 40)

  jal15_label(text_get_cursor_pos) // r0 = column, r1 = row
  cmp(r0, r3),
  jgeu_label(text_print_char_done0) // off screen

  mov(r2, r0), // r2 = column, r1 = row
  jal15_label(text_get_effective_rows) // r0 = rows
  cmp(r1, r0),
  jgeu_label(text_print_char_done0) // off screen

  sw(r0, sp, 18), // rows
  sw(r3, sp, 16), // columns
  sw(r1, sp, 14), // row
  sw(r2, sp, 12), // column

  lw(r5, sp, 2), // ctrl
  andi(r5, 1),
  jnz_label(text_print_char_0) // print everything

  // translate a few codes, e.g. BS, LF, CR
  lw(r0, sp, 0), // value
  andi16(r0, 0x80FF), // isolate character
  cmpi(r0, '\n'),
  je_label(text_print_char_lf)
  cmpi(r0, '\r'),
  je_label(text_print_char_cr)
  cmpi(r0, '\b'),
  je_label(text_print_char_bs)
  j_label(text_print_char_0)

label(text_print_char_done0)
  j_label(text_print_char_done)

label(text_print_char_cr)
  lw(r4, sp, 14), // row
  addi(r4, r4, -1),
  sw(r4, sp, 14), // row
  // fall through
label(text_print_char_lf)
  lw(r3, sp, 16), // columns
  addi(r3, r3, -1),
  sw(r3, sp, 12), // column
  j_label(text_print_char_cur)

label(text_print_char_bs)
  mov(r4, r1), // row
  or(r4, r2),  // row | column
  jz_label(text_print_char_done) // already at top left corner
  addi(r2, r2, -1), // column - 1
  jns_label(text_print_char_bs_1) // skip if >= 0
  lw(r2, sp, 16), // columns
  addi(r2, r2, -1), // columns - 1
  addi(r1, r1, -1), // row - 1
label(text_print_char_bs_1)
  sw(r1, sp, 14), // row
  addi(r4, r2, -1), // column - 1
  sw(r4, sp, 12), // column
  lw(r4, sp, 0), // value
  andi16(r4, 0x7F00), // blank with value's attr
  j_label(text_print_char_0_5)

label(text_print_char_0)
  lw(r4, sp, 0), // value
label(text_print_char_0_5)
  mov(r0, r1), // row
  sac(r0, r0, 2), // row * 5
  sli(r0, 4), // row * 80
  cmpi(r3, 40),
  je_label(text_print_char_1)
  add(r0, r0), // row * 160
label(text_print_char_1)
  sac(r0, r2, 1), // dst_ofs = row * (80 or 160) + column * 2
  li(r1, 0x80), // dst_block
  mov(r2, r4), // value
  li(r3, 1), // word_count
  jal15_label(word_block_set)

label(text_print_char_cur)
  lw(r4, sp, 18), // rows
  lw(r3, sp, 16), // columns
  lw(r2, sp, 14), // row
  lw(r1, sp, 12), // column

  // advance cursor, scrolling if needed
  addi(r1, r1, 1),
  cmp(r1, r3),
  jlu_label(text_print_char_2)

  li(r1, 0),
  addi(r2, r2, 1),
  cmp(r2, r4),
  jlu_label(text_print_char_2)

  lw(r5, sp, 2), // ctrl
  andi(r5, 2),
  jz_label(text_print_char_3) // scroll

  li(r2, 0), // instead of scrolling go back to top left corner
  j_label(text_print_char_2)

label(text_print_char_3)
  addi(r2, r2, -1),
  lw(r0, sp, 0), // value
  andi16(r0, 0x7F00), // blank of same attr
  jal15_label(text_scroll)

label(text_print_char_2)

  mov(r0, r1),
  mov(r1, r2),
  jal15_label(text_set_cursor_pos) // r0 = column, r1 = row

label(text_print_char_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(20),

#undef MODULE
