/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE uart_print_str

// str address in r0 (address in data address space)
label(uart_print_str)
  addi(sp, sp, -6),
  sw(r5, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  mov(r1, r0),

label(uart_print_str_0)
    lb(r0, r1, 0),
    or(r0, r0),
    jz_label(uart_print_str_1)
    addi(r1, r1, 1),

    jal15_label(uart_print_char)
    j_label(uart_print_str_0)

label(uart_print_str_1)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r5, sp, 4),
  last(6),

#undef MODULE
