/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE uart_print_char

// r0 = char
label(uart_print_char)
  push(r1),
  push(r0),

  li16(r1, UART_BASE_ADDR + UART_REG_STATUS), // UART status reg addr, r-o: bit1=tx_ready, bit0=rx_valid

label(uart_print_char_wait_tx_ready)
    mrs(r0, r1), // read UART status
    andi(r0, 2), // check tx_ready
    jz_label(uart_print_char_wait_tx_ready) // loop until can transmit data

  addi(r1, r1, UART_REG_DATA - UART_REG_STATUS), // UART data reg addr, r/w

  pop(r0),
  msr(r1, r0), // output char to UART

  pop(r1),
  addi(pc, r5, 0),

#undef MODULE
