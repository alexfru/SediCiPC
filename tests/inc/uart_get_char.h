/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE uart_get_char

// r0 in = 0 for waiting or 1 for no waiting
// r0 out = char (or 0xFFFF if unavailable yet)
label(uart_get_char)
  push(r1),
  push(r0),

  li16(r1, UART_BASE_ADDR + UART_REG_STATUS), // UART status reg addr, r-o: bit1=tx_ready, bit0=rx_valid

label(uart_get_char_wait_rx_valid)
    mrs(r0, r1), // read UART status
    andi(r0, 1), // check rx_valid
    jnz_label(uart_get_char_available)

    lw(r0, sp, 0),
    or(r0, r0),
    jz_label(uart_get_char_wait_rx_valid) // loop until data becomes available

  li(r0, -1),
  j_label(uart_get_char_done)

label(uart_get_char_available)

  addi(r1, r1, UART_REG_DATA - UART_REG_STATUS), // UART data reg addr, r/w
  mrs(r0, r1), // get char from UART

label(uart_get_char_done)
  pop(r1), // original r0 value
  pop(r1),
  addi(pc, r5, 0),

#undef MODULE
