/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE uart_dump_regs

label(uart_dump_regs)
  addi(sp, sp, -24),
  sw(r5, sp, 22), // N.B. r5 = caller's pc
  sw(r5, sp, 20), // placeholder for caller's sp
  sw(r4, sp, 18),
  sw(r3, sp, 16),
  sw(r2, sp, 14),
  sw(r1, sp, 12),
  sw(r0, sp, 10),

  addi(r5, sp, 24),
  sw(r5, sp, 20), // caller's sp

  larpc15_label(r0, uart_dump_regs_head)
  jal15_label(uart_print_pstr)

  larpc15_label(r3, uart_dump_regs_names) // r0's name
  addi(r4, sp, 10), // r0's addr on stack
  li(r5, 7), // 7 regs

label(uart_dump_regs_1)
    push(r5),

    li(r0, ' '),
    jal15_label(uart_print_char)

    mov(r0, r3),
    jal15_label(uart_print_pstr)
    addi(r3, r3, 4),

    addi(r0, sp, 2), // avoid overwriting r5 on stack
    lw(r1, r4, 0),
    li(r2, '0'),
    jal15_label(u16toh)
    jal15_label(uart_print_str)
    addi(r4, r4, 2),

    pop(r5),
    addi(r5, r5, -1),
    jnz_label(uart_dump_regs_1)

  larpc15_label(r0, uart_dump_regs_tail)
  jal15_label(uart_print_pstr)

  lw(r5, sp, 22),
  lw(r4, sp, 18),
  lw(r3, sp, 16),
  lw(r2, sp, 14),
  lw(r1, sp, 12),
  lw(r0, sp, 10),
  last(24),

label(uart_dump_regs_head)
  const8x2('[', '\0'),
label(uart_dump_regs_tail)
  const8x4(' ', ']', '\r', '\n'),
  const8(0),
label(uart_dump_regs_names)
  const8x4('r', '0', '=', '\0'),
  const8x4('r', '1', '=', '\0'),
  const8x4('r', '2', '=', '\0'),
  const8x4('r', '3', '=', '\0'),
  const8x4('r', '4', '=', '\0'),
  const8x4('s', 'p', '=', '\0'),
  const8x4('p', 'c', '=', '\0'),

#undef MODULE
