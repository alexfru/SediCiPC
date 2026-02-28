/*
Copyright (c) 2025-2026, Alexey Frunze
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.
2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
*/

/*
 * SediCiPU and SediCi PC.
 *
 * ROM test.
 */

/*
 * How to properly include this file:
 *
 *   `define ROM_CODE
 *   `include "romtest.vh"
 *   `undef ROM_CODE
 *
 * Alternatively, disable this file in the list of Verilog files in the EDA
 * or do not include it in the project at all as this code alone, ouside
 * of its context, doesn't look like any Verilog code and the compiler may
 * choke on it.
 */

//`ifdef ROM_CODE

`include "hwregaddrs.vh"
`include "hwregs.vh"

/*
 * Synthesizable ROM code.
 *
 * N.B. The last instruction in this list shouldn't be followed by a comma.
 */

`define SWI_2 'h42
`define SWI_2_LEN (2*10)
`define SWI_3 (`SWI_2 + `SWI_2_LEN)
`define SWI_3_LEN (2*9)
`define SWI_4 (`SWI_3 + `SWI_3_LEN)
`define SWI_4_LEN (2*20)
`define SWI_5 (`SWI_4 + `SWI_4_LEN)
`define SWI_5_LEN (2*27)
`define SWI_6 (`SWI_5 + `SWI_5_LEN)
`define SWI_6_LEN (2*18)
`define SWI_7 (`SWI_6 + `SWI_6_LEN)
`define SWI_7_LEN (2*5)
`define SWI_31 (`SWI_7 + `SWI_7_LEN)
`define SWI_31_LEN (2*(31 + 2 + 12))
`define START (`SWI_31 + `SWI_31_LEN)

  `lw(PC, PC, 0),   // 00 // skip all ISR entry points, jump to Start...
  `const16(`START),  // 02 // reserved for a distant jump like this
  `j((`SWI_2 - 'h06) / 2),  // 04
  `j((`SWI_3 - 'h08) / 2),  // 06
  `jal((`SWI_4 - 'h0A) / 2),  // 08
  `jal((`SWI_5 - 'h0C) / 2),  // 0A
  `jal((`SWI_6 - 'h0E) / 2),  // 0C
  `jal((`SWI_7 - 'h10) / 2),  // 0E
  `reti(), // 10
  `reti(), // 12
  `reti(), // 14
  `reti(), // 16
  `reti(), // 18
  `reti(), // 1A
  `reti(), // 1C
  `reti(), // 1E
  `reti(), // 20
  `reti(), // 22
  `reti(), // 24
  `reti(), // 26
  `reti(), // 28
  `reti(), // 2A
  `reti(), // 2C
  `reti(), // 2E
  `reti(), // 30
  `reti(), // 32
  `reti(), // 34
  `reti(), // 36
  `reti(), // 38
  `reti(), // 3A
  `reti(), // 3C
  // Common IRQ ISR at 0x3E:
  `lw(PC, PC, 0),
  `const16(`SWI_31),

//// 10 instructions. ////
  // SWI 2 ISR (disable hardware/external interrupts):
  //   outs:
  //     r0 bit 0 = old interrupt enable flag
  `addi(SP, SP, -4), // sp+2 points to return address and interrupt enable flag on stack
  `sw(R1, SP, 0), // save r1
  `lw(R0, SP, 2), // r0 contains old interrupt enable flag
  `addi(R1, R0, 2), // adjust return address by one instruction
  `ori(R1, 1),
  `xori(R1, 1), // clear interrupt enable flag
  `sw(R1, SP, 2), // update return address and interrupt enable flag on stack
  `lw(R1, SP, 0), // restore r1
  `addi(SP, SP, 4), // restore sp
  `reti(), // must restore interrupt enabledness

//// 9 instructions. ////
  // SWI 3 ISR (enable hardware/external interrupts):
  //   outs:
  //     r0 bit 0 = old interrupt enable flag
  `addi(SP, SP, -4), // sp+2 points to return address and interrupt enable flag on stack
  `sw(R1, SP, 0), // save r1
  `lw(R0, SP, 2), // r0 contains old interrupt enable flag
  `addi(R1, R0, 2), // adjust return address by one instruction
  `ori(R1, 1), // set interrupt enable flag
  `sw(R1, SP, 2), // update return address and interrupt enable flag on stack
  `lw(R1, SP, 0), // restore r1
  `addi(SP, SP, 4), // restore sp
  `reti(), // must restore interrupt enabledness

//// 20 instructions. ////
  // SWI 4 ISR (UART transmit char):
  //   ins:
  //     r0 = char to transmit
  //   clobbered: r5
  // Save regs on stack.
  `addi(SP, SP, -6),
  `sw(R4, SP, 2),
  `sw(R3, SP, 0),

   // Adjust the return address by one instruction.
  `lw(R5, SP, 4),
  `addi(R5, R5, 2),
  `sw(R5, SP, 4),
  // Reenable interrupts if they were enabled on entry.
  `andi(R5, 1),
  `jz(1),
  `ei(),

  `li16(R3, `UART_BASE_ADDR + `UART_REG_DATA), // UART data reg addr, r/w
  `addi(R4, R3, `UART_REG_STATUS - `UART_REG_DATA), // UART status reg addr, r-o: bit1=tx_ready, bit0=rx_valid
  `mrs(R5, R4), // read UART status
  `andi(R5, 2), // check tx_ready
  `jz(-3), // loop until can transmit data
  `msr(R3, R0),

  `lw(R3, SP, 0),
  `lw(R4, SP, 2),
  `addi(SP, SP, 6),
  `reti(),

//// 27 instructions. ////
  // SWI 5 ISR (UART transmit 16-bit value as 4 hex digits):
  //   ins:
  //     r0 = value to transmit
  //   clobbered: r5
  // Save regs on stack.
  `addi(SP, SP, -8),
  `sw(R4, SP, 4),
  `sw(R3, SP, 2),
  `sw(R0, SP, 0),

   // Adjust the return address by one instruction.
  `lw(R5, SP, 6),
  `addi(R5, R5, 2),
  `sw(R5, SP, 6),
  // Reenable interrupts if they were enabled on entry.
  `andi(R5, 1),
  `jz(1),
  `ei(),

  `li(R4, 4),
  `mov(R3, R0),

  `rli(R3, 4),
  `mov(R0, R3),
  `andi(R0, 'h0F),
  `cmpi(R0, 10),
  `jgeu(1),
  `addi(R0, R0, -7),
  `addi(R0, R0, "A"-10),
  `swi(4),

  `addi(R4, R4, -1),
  `jnz(-10),

  `lw(R0, SP, 0),
  `lw(R3, SP, 2),
  `lw(R4, SP, 4),
  `addi(SP, SP, 8),
  `reti(),

//// 18 instructions. ////
  // SWI 6 ISR (UART receive char):
  //   outs:
  //     r0 = received char or -1 if none
  //   clobbered: r5
  // Save regs on stack.
  `addi(SP, SP, -6),
  `sw(R4, SP, 2),
  `sw(R3, SP, 0),

   // Adjust the return address by one instruction.
  `lw(R5, SP, 4),
  `addi(R5, R5, 2),
  `sw(R5, SP, 4),

  `li16(R3, `UART_BASE_ADDR + `UART_REG_DATA), // UART data reg addr, r/w
  `addi(R4, R3, `UART_REG_STATUS - `UART_REG_DATA), // UART status reg addr, r-o: bit1=tx_ready, bit0=rx_valid

  `mrs(R5, R4), // read UART status
  `andi(R5, 1), // check rx_valid
  `li(R0, -1),
  `jz(1),
  `mrs(R0, R3), // read UART data

  `lw(R3, SP, 0),
  `lw(R4, SP, 2),
  `addi(SP, SP, 6),
  `reti(),

//// 5 instructions. ////
  // SWI 7 ISR:
  //   ins:
  //     r2 = return address and interrupt enable flag for reti
  //   outs:
  //     r2 = flags upon entry to the ISR
  //     r5: clobbered
  //     flags: preserved
  `addi(SP, SP, -2), // sp points to return address and interrupt enable flag on stack; preserves flags
  `sw(R2, SP, 0),    // update return address
  `m2f(),            // read flags
  `addi(SP, SP, 2),  // preserves flags
  `reti(),           // must restore interrupt enabledness

//// 31 + 2 + 12 instructions. ////
  // Common IRQ ISR/SWI 31:
//// Prolog: 31 instructions. ////
  // Save regs on stack. N.B. return address is at sp - 2.
  `addi(SP, SP, -16), // doesn't affect flags
  `sw(R5, SP, 12),
  `sw(R4, SP, 10),
  `sw(R3, SP, 8),
  `sw(R2, SP, 6),
  `sw(R1, SP, 4),
  `sw(R0, SP, 2),
  `m2f(),
  `sw(R2, SP, 0), // save flags too

  // r1 = original flags.
  `mov(R1, R2),

  // r3 = mask of requested/clear field.
  `li16(R3, 16'h3F<<4),

  // Ensure there's at least one IRQ being requested.
  `mov(R0, R2),
  `sri(R0, 10),
  `sli(R0, 4),
  `and(R2, R0), // mask masked IRQs
  `jz(-1),

  // r0 = mask for the lowest-numbered requested IRQ.
  `mov(R0, R2),
  `neg(R2),
  `and(R0, R2),

  // Clear the IRQ and mask the IRQ and all higher-numbered IRQs.
  `mov(R2, R1),
  `or(R2, R3),
  `xor(R2, R0),
  `mf2(),
  `or(R2, R3),
  `mov(R4, R0),
  `sli(R4, 6),
  `addi(R4, R4, -1),
  `and(R2, R4),
  `mf2(),

  // Can enable interrupts for other/nested IRQs now.
  `ei(),
//// Prolog end. ////

  // Can now handle the IRQ.


//// 2 instructions. ////
  // Print "*".
  `li(R0, "*"),
  `swi(4),
//// 2 instructions. ////


//// Epilog: 12 instructions. ////
  // Restore regs from stack and return.
  `di(), // make sure ints are disabled now to protect return address on stack
  `lw(R2, SP, 0),
  `or(R2, R3),
  `mf2(), // unmask the IRQ, restore flags
  `lw(R0, SP, 2),
  `lw(R1, SP, 4),
  `lw(R2, SP, 6),
  `lw(R3, SP, 8),
  `lw(R4, SP, 10),
  `lw(R5, SP, 12),
  `addi(SP, SP, 16), // doesn't affect flags
  `reti(),
//// Epilog end. ////

  // Start:
`ifndef UNDEFINED
  // All LEDs off.
  `li16(R0, `LEDS_BASE_ADDR + `LEDS_REG_STATE),
  `li(R1, 0),
  `msr(R0, R1),
`endif

`ifdef UNDEFINED
  // A delay for the PLL to settle before we use the UART.
  `li16(R0, 2048),
  `addi(R0, R0, -1),
  `jnz(-2),
`endif

  // Early tests not accessing data memory nor enabling/using interrupts.
`ifdef TEST_PASSED
`undef TEST_PASSED
`endif
`define TEST_PASSED(UNUSED) `nop()
`include "test0.vh"
`ifndef UNDEFINED
  // LED0 on.
  `li16(R0, `LEDS_BASE_ADDR + `LEDS_REG_STATE),
  `mrs(R1, R0),
  `ori(R1, 1),
  `msr(R0, R1),
`endif

  /*
   * Set up a usable stack and a data area in one 16KB block ('h80).
   * Data space address range 'h0000 through 'h3FFF falls under mem selector 4.
   */
  `li16(R0, 'h4000),
  `addi(SP, R0, 0),
  `li(R1, 'h80), `li(R0, 4), `msr(R0, R1), `mrs(R5, R0), `expect_r16(R5, 'h80),

  /*
   * Middle tests accessing data memory (stack) and using software interrupts
   * (these tests mask IRQs, toggle the enable interrupt flag but do not use
   * hardware interrupts yet).
   */
`include "test1.vh"
`ifndef UNDEFINED
  // LED1 on.
  `li16(R0, `LEDS_BASE_ADDR + `LEDS_REG_STATE),
  `mrs(R1, R0),
  `ori(R1, 2),
  `msr(R0, R1),
`endif

`ifndef UNDEFINED
  // Unmask button IRQ and enable interrupts, so button IRQ can be handled.
`define FLAGS_BASE (16'h1 << (10 + `BUTTONS_IRQ)) | (16'h1 << (4 + `BUTTONS_IRQ))
  `li16(R2, `FLAGS_BASE),
  `mf2(),
  `ei(),
`endif

  `li16(R0, 'h1234), `swi(5), `li(R0, 'h0A), `swi(4),

  /*
   * Late tests: the rest of the tests (more varied and detailed).
   * They keep interrupts enabled and IRQs unmasked.
   */
`ifdef TEST_PASSED
`undef TEST_PASSED
`endif
`define TEST_PASSED(UNUSED) `li16(R0, `__LINE__), `swi(5), `li(R0, 'h0A), `swi(4)
`include "test2.vh"
`ifndef UNDEFINED
  // LED2 on.
  `li16(R0, `LEDS_BASE_ADDR + `LEDS_REG_STATE),
  `mrs(R1, R0),
  `ori(R1, 4),
  `msr(R0, R1),
`endif

  `li16(R0, -1), `swi(5), `li(R0, 'h0A), `swi(4), // end of tests

  `addi(R0, PC, 0), `swi(5), `li(R0, 'h0A), `swi(4), // approx. code size so far

`ifndef UNDEFINED
  `li16(R0, `VGA_BASE_ADDR + `VGA_REG_MODE),
  `mrs(R1, R0),
  `addi(R1, R1, 1),
  `msr(R0, R1), // mode += 1: VGA_MODE_TEXT80X60
  `addi(R0, R0, `VGA_REG_BLINKER_V_START - `VGA_REG_MODE),
  `mrs(R1, R0),
  `addi(R1, R1, -14),
  `msr(R0, R1), // blinker_v_start -= 14: 0

  `jal(8), // r5 = address of the attributes
  `const16('h0600),`const16('h0700),`const16('h0A00),`const16('h0B00),`const16('h0E00),`const16('h0F00),`const16('h1700),`const16('h1E00),
  `const16('h1F00),`const16('h4E00),`const16('h4F00),`const16('h5F00),`const16('h6000),`const16('h7000),`const16('h7100),`const16('h7900),

  `li16(R0, (0*80+0)*2), // screen location

  `li(R1, 0), // index into font, chars 0-255
  `li(R2, 8), // 8 chars vertically
    `li(R3, 32), // 32 chars horizontally
      `lwp(R4, R5),
//      `li16(R4, 'h0A00),
      `or(R4, R1),
      `sw(R4, R0, 0),

      `addi(R0, R0, 2),
      `addi(R1, R1, 1),
      `addi(R3, R3, -1),
    `jnz(-7),
    `addi16(R0, 2*(80-32)),
    `addi(R5, R5, 2),
    `addi(R2, R2, -1),
  `jnz(-13),

  `li16(R1, 'h8000), // index into font, chars 256-511
  `li(R2, 8), // 8 chars vertically
    `li(R3, 32), // 32 chars horizontally
      `lwp(R4, R5),
//      `li16(R4, 'h1F00),
      `or(R4, R1),
      `sw(R4, R0, 0),

      `addi(R0, R0, 2),
      `addi(R1, R1, 1),
      `addi(R3, R3, -1),
    `jnz(-7),
    `addi16(R0, 2*(80-32)),
    `addi(R5, R5, 2),
    `addi(R2, R2, -1),
  `jnz(-13),

`endif

  `li16(R4, (16*80+0)*2), // screen location

  `li16(R1, 'h1234), /* A468, A449 */

  `ori(R0, 'h7F),    /* 1C7F */
  `lw(R0, R1, 6),    /* 2086 */
  `addi(R0, R0, 1),  /* 8001 */
  `sw(R0, R1, 6),    /* 6086 */

   // Receive UART data, if any
  `swi(6),
  `or(R0, R0),
  `js(-7), // jump if no data (R0 == -1)

  // Make UART data upper-case
  `cmpi9(R0, "a"),
  `jlu(4),
  `cmpi9(R0, "z"),
  `jgu(1),
  `xori(R0, 'h20), // a...z -> A...Z

  // Transmit upper-cased data back to UART
  `swi(4),

  `j(-16),


  `j(-1)

//`endif // ROM_CODE
