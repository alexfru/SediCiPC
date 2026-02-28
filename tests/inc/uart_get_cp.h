/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE uart_get_cp

// ins:
//   TBD!!! r0 = 0 for waiting or 1 for no waiting
// outs:
//   r0 = code point's 16 least significant bits
//   r1 = code point's 16 most significant bits
label(uart_get_cp)
  addi(sp, sp, -12),
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
//  sw(r?, sp, 2),
//  sw(r?, sp, 0), // 4-byte buffer

label(uart_get_cp_restart)
  addi(r3, sp, 0),
  li(r4, 0),

label(uart_get_cp_loop)
  li(r0, 0), // blocking/waiting call
  jal15_label(uart_get_char)

  sb(r0, r3, 0),
  addi(r3, r3, 1),
  addi(r4, r4, 1),

  sub(r3, r4),
  jal15_label(utf8tocp)
  add(r3, r4),
  cmpi(r2, 8),
  jlu_label(uart_get_cp_done) // enough bytes, no error

  cmpi(r2, 16),
  jlu_label(uart_get_cp_loop) // more bytes needed

  // Unexpected/corrupted data, drop it
  // TBD!!! drop byte by byte???
  j_label(uart_get_cp_restart)

label(uart_get_cp_done)
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(12),

#undef MODULE
