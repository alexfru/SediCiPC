/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE get_pixel

// Gets the color of the pixel at a given screen location
// in the current graphics mode.
//
// The pixel must be within the screen boundaries.
// IOW, no error checking.
//
// ins:
//   r0 = x
//   r1 = y
// outs:
//   r2 = color
label(get_pixel)
  addi(sp, sp, -8),
  sw(r5, sp, 6),
  sw(r3, sp, 4),
  sw(r1, sp, 2), // y
  sw(r0, sp, 0), // x

  larpc15_label(r5, video_mode_params_dt_ptr)
  lwp(r5, r5),

  // Compute screen address
  // N.B. the screen width in pixels is (5 << sh), where 6 <= sh <= 7,
  // IOW, 320 or 640.
  lb(r2, r5, 14), // r2 = sh - log2(pixels per byte)
  lb(r3, r5, 9), // r3 = log2(pixels per byte)
  sl(r1, r2),     // r1 = y * (sh - log2(pixels per byte))
  sac(r1, r1, 2), // r1 = y * width in bytes
  sr(r0, r3),     // r0 = x >> log2(pixels per byte)
  lw(r2, r5, 0), // r2 = address of video buffer
  add(r1, r0),    // r1 = y * width in bytes + (x >> log2(pixels per byte)) = byte offset of pixel
  add(r1, r2), // r1 = byte address of pixel

  lw(r0, sp, 0), // r0 = x
  lb(r2, r5, 11), // pixels per byte - 1
  lb(r3, r5, 8), // log2(bits per pixel)
  cpl(r0),
  and(r0, r2),   // r0 = ~x % pixels per byte = position of pixel in byte
  sl(r0, r3), // r0 = bit position of pixel in byte

  lb(r3, r1, 0), // load byte
  lb(r2, r5, 6), // colors - 1
  rr(r3, r0),    // rotate so that pixel of interest is in bit 0
  and(r2, r3),   // isolate pixel

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r3, sp, 4),
  lw(r5, sp, 6),
  last(8),

#undef MODULE
