/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE umul16w

// multiplication subroutine
// r1:r0 = r0 * r1
label(umul16w)
  addi(sp, sp, -6),
  sw(r4, sp, 4),
  sw(r3, sp, 2),
  sw(r2, sp, 0),

  mov(r3, r0),
  mov(r4, r1),
  li(r2, 0),

  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),

  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),

  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),

  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),
  add22adc33(), cadd24adc3z(),

  mov(r0, r2),
  mov(r1, r3),

  lw(r2, sp, 0),
  lw(r3, sp, 2),
  lw(r4, sp, 4),
  last(6),

#undef MODULE
