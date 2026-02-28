/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE prng_xorshift16

// in/out:
//   r0 = address of last 16-bit value/seed (value must not be 0)
label(prng_xorshift16)
  addi(sp, sp, -4),
  sw(r2, sp, 2),
  sw(r1, sp, 0),

  lw(r1, r0, 0),

  mov(r2, r1),
  sli(r2, 7),
  xor(r1, r2),

  mov(r2, r1),
  sri(r2, 9),
  xor(r1, r2),

  mov(r2, r1),
  sli(r2, 8),
  xor(r1, r2),

  sw(r1, r0, 0),

  lw(r1, sp, 0),
  lw(r2, sp, 2),
  last(4),

#undef MODULE
