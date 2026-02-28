/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE uart_print_space

label(uart_print_space)
  push(r5),
  push(r0),
  li(r0, ' '),
  jal15_label(uart_print_char)
  pop(r0),
  pop(r5),
  addi(pc, r5, 0),

#undef MODULE
