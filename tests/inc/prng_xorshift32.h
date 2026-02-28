/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE prng_xorshift32

// in/out:
//   r0 = address of last 32-bit value/seed (value must not be 0)
label(prng_xorshift32)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r4, sp, 6),
  sw(r3, sp, 4),
  sw(r2, sp, 2),
  sw(r1, sp, 0),

  // r2:r1 = last 32-bit value/seed
  lw(r1, r0, 0),
  lw(r2, r0, 2),

  // r2:r1 ^= r2:r1 << 13
  mov(r3, r1),
  mov(r5, r1),
  mov(r4, r2),
  sli(r3, 13),
  sri(r5, 16 - 13),
  sli(r4, 13),
  or(r4, r5),
  xor(r1, r3),
  xor(r2, r4),

  // r2:r1 ^= r2:r1 >> 17
  mov(r3, r2),
  sri(r3, 1),
  xor(r1, r3),

  // r2:r1 ^= r2:r1 << 5
  mov(r3, r1),
  mov(r5, r1),
  mov(r4, r2),
  sli(r3, 5),
  sri(r5, 16 - 5),
  sli(r4, 5),
  or(r4, r5),
  xor(r1, r3),
  xor(r2, r4),

  // r2:r1 = next 32-bit value/seed
  sw(r1, r0, 0),
  sw(r2, r0, 2),

  lw(r1, sp, 0),
  lw(r2, sp, 2),
  lw(r3, sp, 4),
  lw(r4, sp, 6),
  lw(r5, sp, 8),
  last(10),

#undef MODULE
