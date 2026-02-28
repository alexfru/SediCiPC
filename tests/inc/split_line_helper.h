/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE split_line_helper

// Given a horizontal line from xmin to xmax (inclusive) in
// the current graphics (not text!) mode, split it into 3
// parts in terms of updating the video memory:
//   1. partially updated byte containing xmin, if any
//   2. wholly updated byte(s), if any
//   3. partially updated byte containing xmax, if any
//
// For the bytes that need to be partially updated with
// pixels at xmin and xmax, returns just masks, m1 and m3,
// respectively. 1's in said masks tell which bits need
// to be preserved in the partially updated bytes. A zero
// mask means there's no partially updated byte at this
// line end.
// For the "middle" bytes that need to be completely filled
// with new pixels, just returns the number of such bytes,
// l2, possibly zero.
//
// ins:
//   r0 = xmin
//   r1 = xmax
// outs:
//   r0 = m1
//   r1 = m3
//   r2 = l2 in bytes
label(split_line_helper)
  addi(sp, sp, -14),
//  sw(r?, sp, 12), // l1 = -xmin & (pixels per byte - 1)
//  sw(r?, sp, 10), // l3 = (xmax + 1) & (pixels per byte - 1)
//  sw(r?, sp, 8), // xmin ^ xmax
//  sw(r?, sp, 6), // len = xmax + 1 - xmin
  sw(r5, sp, 4),
  sw(r4, sp, 2),
  sw(r3, sp, 0),

  // Load pointer to mode params
  larpc15_label(r5, video_mode_params_dt_ptr)
  lwp(r5, r5),

  addi(r2, r1, 1),
  sub(r2, r0), // len = xmax + 1 - xmin
  sw(r2, sp, 6),

  mov(r3, r0),
  xor(r3, r1), // xmin ^ xmax
  sw(r3, sp, 8),

  lb(r4, r5, 11), // pixels per byte - 1
  lb(r3, r5, 8), // log2(bits per pixel)

  addi(r1, r1, 1),
  and(r1, r4), // r1 = l3 = (xmax + 1) & (pixels per byte - 1)
  sw(r1, sp, 10),

  neg(r0),
  and(r0, r4), // r0 = l1 = -xmin & (pixels per byte - 1)
  sw(r0, sp, 12),

  jz_label(split_line_helper_m1_done)
  sl(r0, r3),
  mov(r2, r0),
  li(r0, 0xFF),
  sl(r0, r2),
  zxtb(r0), // r0 = m1 = 0xFF << (l1 << log2(bits per pixel))
label(split_line_helper_m1_done)

  or(r1, r1),
  jz_label(split_line_helper_m3_done)
  sl(r1, r3),
  mov(r2, r1),
  li(r1, 0xFF),
  sr(r1, r2), // r1 = m3 = 0xFF >> (l3 << log2(bits per pixel))
label(split_line_helper_m3_done)

  lw(r2, sp, 6), // r2 = len = xmax - xmin + 1
  lw(r3, sp, 8), // r3 = xmin ^ xmax
  or(r3, r2),
  cmp(r3, r4), // ((xmin ^ xmax) | len) > (pixels per byte - 1) ?
  jgu_label(split_line_helper_not_same_byte)

  or(r0, r1), // r0 = m1 |= m3
  li(r1, 0), // r1 = m3 = 0
  li(r2, 0), // r2 = len = 0
  j_label(split_line_helper_done)

label(split_line_helper_not_same_byte)

  lw(r3, sp, 12), // l1
  lw(r4, sp, 10), // l3
  lb(r5, r5, 9), // r5 = log2(pixels per byte)
  sub(r2, r3),
  sub(r2, r4), // r2 = l2 = len - l1 - l3
  sr(r2, r5), // r2 = l2 >> log2(pixels per byte)

label(split_line_helper_done)
  lw(r3, sp, 0),
  lw(r4, sp, 2),
  lw(r5, sp, 4),
  last(14),

#if 0
void SplitLineHelper(unsigned xmin, unsigned xmax,
                     unsigned* l1, unsigned* l2, unsigned* l3,
                     unsigned char* m1, unsigned char* m3)
{
  unsigned len = xmax - xmin + 1;
  *l1 = -xmin & (pixels_per_byte - 1);
  *l3 = (xmax + 1) & (pixels_per_byte - 1);
  *m1 = *l1 ? 0xFF << (*l1 * bits_per_pixel) : 0;
  *m3 = *l3 ? 0xFF >> (*l3 * bits_per_pixel) : 0;
  if (((xmin ^ xmax) | len) > (pixels_per_byte - 1))
  {
    *l2 = len - *l1 - *l3;
  }
  else
  {
    *l1 = len;
    *l3 = *l2 = 0;
    *m1 |= *m3;
    *m3 = 0;
  }
}
#endif

#undef MODULE
