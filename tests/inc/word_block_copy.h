/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE word_block_copy

// copy data from one block of physical memory to another
// (overlapping source and destination within the same block are supported)
// r0 = dst_ofs
// r1 = dst_block
// r2 = src_ofs
// r3 = src_block
// r4 = word_count
label(word_block_copy)
  addi(sp, sp, -20),
//  sw(r?, sp, 18), // dst_old_block
//  sw(r?, sp, 16), // dst_sel (5 or 7)
//  sw(r?, sp, 14), // src_old_block
//  sw(r?, sp, 12), // src_sel (1 or 3)
  sw(r5, sp, 10),
  sw(r4, sp, 8), // word_count
  sw(r3, sp, 6), // src_block
  sw(r2, sp, 4), // src_ofs
  sw(r1, sp, 2), // dst_block
  sw(r0, sp, 0), // dst_ofs

  or(r4, r4),
  jnz_label(word_block_copy_start)
  j_label(word_block_copy_done2)

label(word_block_copy_start)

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
  jlu_label(word_block_copy_dst_sel)
  li(r4, 7),
label(word_block_copy_dst_sel)
  sw(r4, sp, 16),
  mrs(r0, r4),
  sw(r0, sp, 18),
  lw(r0, sp, 2),
  msr(r4, r0), // sel[5 or 7] = dst_block

  // figure out which sel (1 or 3) to use for src_block,
  // switching that sel's block must not interfere with the executing code:
  //
  // |   0   |   1   |   2   |   3   |   program/code sel
  // +-------+-------+-------+-------+
  // |       |       |  40KB |       |
  // 0KB    16KB    32KB    48KB    64KB program/code ofs
  // +-------+-------+-------+-------+
  // |  sys  |       |       |       |
  //            src       ProgProgProg case 1: code is out of the way
  // ProgProgProgProgProg       src    case 2: code can safely expand up
  //                                           for another ~8KB
  addi(r3, pc, 0),
  cmp(r5, r3),
  li(r3, 1),
  jlu_label(word_block_copy_src_sel)
  li(r3, 3),
label(word_block_copy_src_sel)
  sw(r3, sp, 12),
  mrs(r1, r3),
  sw(r1, sp, 14),
  lw(r1, sp, 6),
  msr(r3, r1), // sel[1 or 3] = src_block

  // source block == destination block?
  cmp(r0, r1),
  jne_label(word_block_copy_different_blks)
  j_label(word_block_copy_same_blk)

label(word_block_copy_different_blks)
  // adjust dst_ofs to use sel5/7
  lw(r5, sp, 0), // dst_ofs
  sli(r5, 2),
  sri(r5, 2),
  sac(r5, r4, 14),

  // adjust src_ofs to use sel1/3
  lw(r4, sp, 4), // src_ofs
  sli(r4, 2),
  sri(r4, 2),
  sac(r4, r3, 14),

  lw(r3, sp, 8), // word_count
label(word_block_copy_1)
    lwp(r2, r4),
    sw(r2, r5, 0),
    addi(r4, r4, 2),
    addi(r5, r5, 2),
    addi(r3, r3, -1),
    jnz_label(word_block_copy_1)

  j_label(word_block_copy_done)

label(word_block_copy_same_blk)
  // adjust dst_ofs and src_ofs to use sel5/7
  lw(r5, sp, 0), // dst_ofs
  sli(r5, 2),
  sri(r5, 2),
  sac(r5, r4, 14),
  mov(r3, r4),
  lw(r4, sp, 4), // src_ofs
  sli(r4, 2),
  sri(r4, 2),
  sac(r4, r3, 14),

  // source and destination may overlap, choose copy direction
  cmp(r5, r4),
  jgeu_label(word_block_copy_backwards)

  lw(r3, sp, 8), // word_count
label(word_block_copy_2)
    lw(r2, r4, 0),
    sw(r2, r5, 0),
    addi(r4, r4, 2),
    addi(r5, r5, 2),
    addi(r3, r3, -1),
    jnz_label(word_block_copy_2)

  j_label(word_block_copy_done)

label(word_block_copy_backwards)

  lw(r3, sp, 8), // word_count
  sac(r4, r3, 1),
  sac(r5, r3, 1),
label(word_block_copy_3)
    addi(r4, r4, -2),
    addi(r5, r5, -2),
    lw(r2, r4, 0),
    sw(r2, r5, 0),
    addi(r3, r3, -1),
    jnz_label(word_block_copy_3)

label(word_block_copy_done)
  lw(r3, sp, 12),
  lw(r1, sp, 14),
  msr(r3, r1), // sel[1 or 3] = src_old_block

  lw(r4, sp, 16),
  lw(r0, sp, 18),
  msr(r4, r0), // sel[5 or 7] = dst_old_block

label(word_block_copy_done2)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(20),

#undef MODULE
