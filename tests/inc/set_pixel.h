/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE set_pixel

// Sets a pixel to a given color in the current graphics mode.
//
// The pixel must be within the screen boundaries.
// The color must not exceed the maximum for the current graphics mode.
// IOW, no error checking.
//
// ins:
//   r0 = x
//   r1 = y
//   r2 = color
label(set_pixel)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r4, sp, 6),
  sw(r3, sp, 4),
  sw(r1, sp, 2), // y
  sw(r0, sp, 0), // x

  larpc15_label(r5, video_mode_params_dt_ptr)
  lwp(r5, r5),

  // Compute screen address
  // N.B. the screen width in pixels is (5 << sh), where 6 <= sh <= 7,
  // IOW, 320 or 640.
  lb(r4, r5, 14), // r4 = sh - log2(pixels per byte)
  lb(r3, r5, 9), // r3 = log2(pixels per byte)
  sl(r1, r4),     // r1 = y * (sh - log2(pixels per byte))
  sac(r1, r1, 2), // r1 = y * width in bytes
  sr(r0, r3),     // r0 = x >> log2(pixels per byte)
  lw(r4, r5, 0), // r4 = address of video buffer
  add(r1, r0),    // r1 = y * width in bytes + (x >> log2(pixels per byte)) = byte offset of pixel
  add(r1, r4), // r1 = byte address of pixel

  lw(r0, sp, 0), // r0 = x
  lb(r4, r5, 11), // pixels per byte - 1
  lb(r3, r5, 8), // log2(bits per pixel)
  cpl(r0),
  and(r0, r4),   // r0 = ~x % pixels per byte = position of pixel in byte
  sl(r0, r3), // r0 = bit position of pixel in byte

  lb(r3, r1, 0), // load byte
  lb(r4, r5, 6), // colors - 1
  rr(r3, r0),    // rotate so that pixel of interest is in bit 0
  or(r3, r4),
  xor(r3, r4),   // zero out old pixel
  or(r3, r2),    // deposit new pixel
  rl(r3, r0),    // rotate back
  sb(r3, r1, 0), // store byte back

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r3, sp, 4),
  lw(r4, sp, 6),
  lw(r5, sp, 8),
  last(10),

#undef MODULE
