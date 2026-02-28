/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE word_block_set

// r0 = dst_ofs
// r1 = dst_block
// r2 = value
// r3 = word_count
label(word_block_set)
  addi(sp, sp, -16),
//  sw(r?, sp, 14), // dst_old_block
//  sw(r?, sp, 12), // dst_sel (5 or 7)
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6), // word_count
  sw(r2, sp, 4), // value
  sw(r1, sp, 2), // dst_block
  sw(r0, sp, 0), // dst_ofs

  or(r3, r3),
  jz_label(word_block_set_done)

  // figure out which sel (5 or 7) to use for dst_block,
  // switching that sel's block must not interfere with the stack:
  //
  // |   4   |   5   |   6   |   7   |   data sel
  // +-------+-------+-------+-------+
  // |       |       |  40KB |       |
  // 0KB    16KB    32KB    48KB    64KB data ofs
  // +-------+-------+-------+-------+
  // |  sys  |       |       |       |
  //            dst       StkStkStkStk case 1: stack can safely expand down
  //                                           for another ~8KB
  // StkStkStkStkStkStkStk      dst    case 2: stack is out of the way
  li16(r5, 40960),
  addi(r4, sp, 0),
  cmp(r5, r4),
  li(r4, 5),
  jlu_label(word_block_set_dst_sel)
  li(r4, 7),
label(word_block_set_dst_sel)
  sw(r4, sp, 12),
  mrs(r0, r4),
  sw(r0, sp, 14),
  lw(r0, sp, 2),
  msr(r4, r0), // sel[5 or 7] = dst_block

  // adjust dst_ofs and src_ofs to use sel5/7
  lw(r5, sp, 0), // dst_ofs
  sli(r5, 2),
  sri(r5, 2),
  sac(r5, r4, 14),

  lw(r3, sp, 6), // word_count
  lw(r2, sp, 4), // value
label(word_block_set_1)
    sw(r2, r5, 0),
    addi(r5, r5, 2),
    addi(r3, r3, -1),
    jnz_label(word_block_set_1)

  lw(r4, sp, 12),
  lw(r0, sp, 14),
  msr(r4, r0), // sel[5 or 7] = dst_old_block

label(word_block_set_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(16),

#undef MODULE
