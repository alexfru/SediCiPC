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
 * SediCi PC.
 *
 * UART boot loader of hex files.
 */

//`ifdef ROM_CODE

`include "hwregaddrs.vh"
`include "hwregs.vh"

//`define UARTBOOT_SIMULATE_DELAY

`ifdef UNDEFINED
// :LLAAAAAADD*CC
typedef enum
{
  /*0*/ SWAIT_COLON,
  /*1*/ SWAIT_LENGTH,
  /*2*/ SWAIT_REST
} tFSMState;
`endif

`define SWAIT_COLON  0
`define SWAIT_LENGTH 1
`define SWAIT_REST   2

`ifdef UNDEFINED
typedef struct
{
  /*+00*/ uchar state; // tFSMState
  /*+01*/ uchar err;
  /*+02*/ uchar got_data;
  /*+03*/ uchar checksum;
  /*+04*/ uint hexcnt;
  /*+06*/ uint buf_idx;
`define ADDR_LEN 3
`define MAX_DATA_LEN 16
`define MAX_BUF_LEN (/*data length*/1 + `ADDR_LEN + `MAX_DATA_LEN + /*checksum*/1)
  /*+08*/ uchar buf[`MAX_BUF_LEN];
  /*+1D*/
} tState;
`endif

`define ADDR_LEN 3
`define MAX_DATA_LEN 16
`define MAX_BUF_LEN (1 + `ADDR_LEN + `MAX_DATA_LEN + 1 + 1) // trailing padding

`define OFSB_STATE 0
`define OFSB_ERR 1
`define OFSB_GOT_DATA 2
`define OFSB_CHECKSUM 3
`define OFSW_HEX_CNT 4
`define OFSW_BUF_IDX 6
`define OFSB_BUF 8
`define SSIZE (`OFSB_BUF + `MAX_BUF_LEN)

`define MAIN (0)
`define MAIN_LEN (2 * 40)
`define UART_PRINTL (`MAIN + `MAIN_LEN)
`define UART_PRINTL_LEN (2 * 26)
`define UART_GETC (`UART_PRINTL + `UART_PRINTL_LEN)
`define UART_GETC_LEN (2 * 8)
`define ERROR_FMT (`UART_GETC + `UART_GETC_LEN)
`define ERROR_FMT_LEN (2 * 18)
`define ERROR_CHECKSUM (`ERROR_FMT + `ERROR_FMT_LEN)
`define ERROR_CHECKSUM_LEN (2 * 19)
`define STORE_DATA (`ERROR_CHECKSUM + `ERROR_CHECKSUM_LEN)
`ifdef UARTBOOT_SIMULATE_DELAY
`define STORE_DATA_LEN (2 * (35 + 4))
`else
`define STORE_DATA_LEN (2 * 35)
`endif
`define EXEC (`STORE_DATA + `STORE_DATA_LEN)
`define EXEC_LEN (2 * 46) // (2 * 35)
`define PROCESS_CHAR (`EXEC + `EXEC_LEN)
`define PROCESS_CHAR_LEN (2 * 104)

/*
 * START_SP must be 'h4000 or less.
 * 'h1400 leaves the 80x30 text screen area untouched.
 */
`define START_SP 'h1400

//main():
  /*
   * Disable interrupts with the `swi` instruction in case the loader
   * is invoked again as a software reset, allowing to load another program.
   * The memory write (to SP-2) should be benign upon a hardware reset
   * (on software reset SP-2 would typically point to actual memory).
   * N.B. this `swi` instruction is at PC=0 and it jumps to PC=2.
   */
  `swi(1),

  /* Mask all IRQs. */
  `li(R2, 0),
  `mf2(),

  /*
   * Set up a usable stack and a data area in one 16KB block ('h80).
   * Data space address range 'h0000 through 'h3FFF falls under mem selector 4.
   */
  `li16(R0, `START_SP),
  `addi(SP, R0, 0),
  `li(R1, 'h80),
  `li(R0, 4),
  `msr(R0, R1),

  /*
   * Set the attribute of the top left character to white on black,
   * so the blinking cursor is initially visible (the video buffer
   * starts at the beginning of the RAM and the default mode is text).
   */
  `li(R0, 0),
  `lb(R1, R0, 1),
  `ori(R1, 'h7F), // white on white, preserving character code's bit 8
  `xori(R1, 'h70), // white on black, preserving character code
  `sb(R1, R0, 1),

  `addi(SP, SP, -`SSIZE),
  `mov(R4, SP),

  `li(R0, `SWAIT_COLON),
  `sb(R0, R4, `OFSB_STATE),
  `li(R0, 0),
  `sb(R0, R4, `OFSB_ERR),
  `sb(R0, R4, `OFSB_GOT_DATA),
  `jal(7),
  `const16('h0A0D),`chpair("UA"),`chpair("RT"),`chpair("BO"),`chpair("OT"),`const16('h0A0D),`const16(0),
  `mov(R0, R5),
  `jal_abs(`UART_PRINTL), // uart_printl("\nUARTBOOT\n")

  `jal_abs(`UART_GETC), // uart_getc()
  `jal_abs(`PROCESS_CHAR), // process_char()
  `j(-7),


`ifdef UNDEFINED
void uart_printl(const char* s);
`endif

// R0 = s in program/code memory, word-aligned
  `push(R2),
  `push(R3),
  `push(R4),
  `push(R5),

  `li16(R5, `UART_BASE_ADDR + `UART_REG_DATA), // UART data reg addr, r/w
  `addi(R4, R5, `UART_REG_STATUS - `UART_REG_DATA), // UART status reg addr, r-o: bit1=tx_ready, bit0=rx_valid
  `li(R2, 0), // shift count, alternating between 0 and 8

  `lwp(R1, R0),
  `sr(R1, R2),
  `xori(R2, 8),
  `jnz(1),
  `addi(R0, R0, 2), // s += 2
  `zxtb(R1),
  `or(R1, R1),
  `jz(5),

  `mrs(R3, R4), // read UART status
  `andi(R3, 2), // check tx_ready
  `jz(-3), // loop until can transmit data
  `msr(R5, R1),

  `j(-13),

  `pop(R5),
  `pop(R4),
  `pop(R3),
  `pop(R2),
  `addi(PC, R5, 0),


`ifdef UNDEFINED
int uart_getc(void);
`endif

  `li16(R1, `UART_BASE_ADDR + `UART_REG_STATUS), // UART status reg addr, r-o: bit1=tx_ready, bit0=rx_valid

  `mrs(R0, R1), // read UART status
  `andi(R0, 1), // check rx_valid
  `jz(-3), // loop until data available

  `addi(R1, R1, `UART_REG_DATA - `UART_REG_STATUS), // UART data reg addr, r/w
  `mrs(R0, R1),

  `addi(PC, R5, 0),


`ifdef UNDEFINED
void error_fmt(tState *s)
{
  printf("\nERR:FMT\n");
  s->err = 1;
  s->state = SWAIT_COLON;
}
`endif

// R4 = s
  `push(R5),
  `addi(R0, PC, 2 * 9),
  `jal_abs(`UART_PRINTL), // uart_printl("\nERR:FMT\n")
  `pop(R5),

  `li(R0, 1),
  `sb(R0, R4, `OFSB_ERR),
  `li(R0, `SWAIT_COLON),
  `sb(R0, R4, `OFSB_STATE),
  `addi(PC, R5, 0),
  `const16('h0A0D),`chpair("ER"),`chpair("R:"),`chpair("FM"),`chpair("T "),`const16('h0A0D),`const16(0),


`ifdef UNDEFINED
void error_checksum(tState *s)
{
  printf("\nERR:CHKSUM\n");
  s->err = 1;
  s->state = SWAIT_COLON;
}
`endif

// R4 = s
  `push(R5),
  `addi(R0, PC, 2 * 9),
  `jal_abs(`UART_PRINTL), // uart_printl("\nERR:CHKSUM\n")
  `pop(R5),

  `li(R0, 1),
  `sb(R0, R4, `OFSB_ERR),
  `li(R0, `SWAIT_COLON),
  `sb(R0, R4, `OFSB_STATE),
  `addi(PC, R5, 0),
  `const16('h0A0D),`chpair("ER"),`chpair("R:"),`chpair("CH"),`chpair("KS"),`chpair("UM"),`const16('h0A0D),`const16(0),


`ifdef UNDEFINED
void store_data(tState *s)
{
  s->got_data = 1;
  // TBD!!! logic
  // TBD!!! check addr
}
`endif

// R4 = s
  `push(R2),
  `push(R3),
  `push(R4),
  `push(R5),

`ifdef UARTBOOT_SIMULATE_DELAY
  /*
   * Simulate a systematic processing delay that would cause some
   * received characters to be lost unless the UART has a
   * sufficiently large rx FIFO.
   */
  `li16(R0, 1024),
  `addi(R0, R0, -1),
  `jnz(-2),
`endif

  `li(R0, 1),
  `sb(R0, R4, `OFSB_GOT_DATA),

  `lb(R1, R4, `OFSB_BUF), // R1 = data length
  `lb(R3, R4, `OFSB_BUF + 1), // R3 = MSB of 24-bit address (N.B. big-endian)
  `lw(R2, R4, `OFSB_BUF + 2),
  `rli(R2, 8), // R2 = LSW of 24-bit address (N.B. big-endian)

  `addi(R4, R4, `OFSB_BUF + 1 + `ADDR_LEN), // R4 = address of received data

  /*
   *          R3:R2
   * F...6543210:FEDCBA9876543210
   *      DBBBBB bb    16-KB block number to load into memory selector 5
   *             01oooooooooooooo    logical data addr falling into that block
   */
  `mov(R5, R3),
  `mov(R0, R2),
  `add(R0, R0),
  `adc(R5, R5),
  `add(R0, R0),
  `adc(R5, R5), // R5 = DBBBBBbb; N.B. D is 1 for all of data RAM (0 for ROM)
  `li(R0, 5),
  `msr(R0, R5), // memory block selected

  `mov(R5, R2),
  `sli(R5, 2),
  `ori(R5, 1),
  `rli(R5, -2),  // set top bits of logical data addr to select selector 5

  `lb(R0, R4, 0), // load rx data byte
  `sb(R0, R5, 0), // store rx data byte

  `addi(R2, R2, 1),
  `adcz(R3),         // increment phys addr in R3:R2
  `addi(R4, R4, 1),  // increment addr of rx data
  `addi(R1, R1, -1), // decrement data len
  `jnz(-19),

  `pop(R5),
  `pop(R4),
  `pop(R3),
  `pop(R2),
  `addi(PC, R5, 0),


`ifdef UNDEFINED
void exec(tState *s)
{
  if (s->err || !s->got_data)
  {
    // If there's been an error (other than a missing leading colon),
    // don't transfer control to the entry point automatically.
    // Allow for (re)loading/repeating.
    printf("\nERR;REPEAT\n");
    // Can repeat, though.
    s->err = 0;
    s->state = SWAIT_COLON;
    return;
  }

  printf("\nOK\n");
  // TBD!!! logic
  // TBD!!! check addr
}
`endif

// R4 = s
  `lb(R0, R4, `OFSB_ERR),
  `lb(R1, R4, `OFSB_GOT_DATA),
  `xori(R1, 1),
  `or(R0, R1),
  `jz(19),
  `li(R0, 0),
  `sb(R0, R4, `OFSB_ERR),
  `li(R0, `SWAIT_COLON),
  `sb(R0, R4, `OFSB_STATE),

  `push(R5),
  `addi(R0, PC, 2 * 5),
  `jal_abs(`UART_PRINTL), // uart_printl("\nERR;REPEAT\n")
  `pop(R5),
  `addi(PC, R5, 0),
  `const16('h0A0D),`chpair("ER"),`chpair("R;"),`chpair("RE"),`chpair("PE"),`chpair("AT"),`const16('h0A0D),`const16(0),

`ifdef UNDEFINED
  `push(R5),
  `addi(R0, PC, 2 * 5),
  `jal_abs(`UART_PRINTL), // uart_printl("\nOK\n")
  `pop(R5),
  // TBD!!! logic
  // TBD!!! check addr
  `addi(PC, R5, 0),
  `const16('h0A0D),`chpair("OK"),`const16('h0A0D),`const16(0),
`else
  `addi(R5, PC, 2 * 7), // return address is after string
  `addi(R0, PC, 2 * 2),
  `j_abs(`UART_PRINTL), // uart_printl("\nOK\n")
  `const16('h0A0D),`chpair("OK"),`const16('h0A0D),`const16(0),

  `li(R0, 0),
  `li(R1, 1),
  `msr(R1, R0), // now both selector 0 and 1 point to memory block 0
                // containing this loader

  `lw(R0, R4, `OFSB_BUF + 2),
  `rli(R0, 8), // R0 = entry point's PC (N.B. big-endian)
  `mov(R2, R0),
  `sri(R2, 14), // R2 = entry point's selector
  `jnz(3), // if it's not 0, we'll jump to entry point directly
  `addi(R3, PC, 2 * 2),
  `sac(R3, R1, 14),
  `addi(PC, R3, 0), // otherwise first jump to next instruction
                    // using selector 1 instead of selector 0
  // N.B. j_abs() and jal_abs() won't work beyond this point

  `lb(R1, R4, `OFSB_BUF + 1), // R1 = entry point's memory block
  `msr(R2, R1), // entry point's selector points to entry point's memory block

  `addi(PC, R0, 0), // jump to entry point
`endif


`ifdef UNDEFINED
void process_char(tState *s, uchar ch)
{
`endif

// R0 = ch, R4 = s
  `push(R5),
  `mov(R2, R0),

`ifdef UNDEFINED
  if (s->state == SWAIT_COLON)
  {
    if (ch == ':')
    {
lcolon:
      s->buf_idx = 0;
      s->checksum = 0;
      s->hexcnt = 2;
      s->state = SWAIT_LENGTH;
    }
  }
`endif

  `lb(R1, R4, `OFSB_STATE),
  `cmpi(R1, `SWAIT_COLON),
  `jne(11),

  `cmpi(R0, ":"),
  `jne(7),

//lcolon:
  `li(R1, 0),
  `sw(R1, R4, `OFSW_BUF_IDX),
  `sb(R1, R4, `OFSB_CHECKSUM),
  `li(R1, 2),
  `sw(R1, R4, `OFSW_HEX_CNT),
  `li(R1, `SWAIT_LENGTH),
  `sb(R1, R4, `OFSB_STATE),

  `pop(R5),
  `addi(PC, R5, 0),

`ifdef UNDEFINED
  else
  {
    uint c;
    if ((uint)ch - 'a' <= 'z' - 'a')
      ch -= 'a' - 'A';
    if (ch >= '0' && ch <= '9')
      c = ch - '0';
    else if (ch >= 'A' && ch <= 'F')
      c = ch - ('A' - 10);
`endif

  `addi16(R0, -`U("a")),
  `cmpi(R0, "f" - "a"),
  `jgu(2),
  `addi(R0, R0, 10),
  `j(16),
  `addi(R0, R0, "a" - "A"),
  `cmpi(R0, "F" - "A"),
  `jgu(2),
  `addi(R0, R0, 10),
  `j(11),
  `addi(R0, R0, "A" - "0"),
  `cmpi(R0, 9),
  `jleu(8),

`ifdef UNDEFINED
    else
    {
      error_fmt(s);
      if (ch == ':')
        goto lcolon;
      else
        return;
    }
`endif

  `jal_abs(`ERROR_FMT), // error_fmt(s)
  `cmpi(R2, ":"),
  `jne(1),
  `j(-29), // goto lcolon

  `pop(R5),
  `addi(PC, R5, 0),

`ifdef UNDEFINED
    if (s->hexcnt & 1)
    {
      s->buf[s->buf_idx] |= c;
      s->checksum += s->buf[s->buf_idx++];
    }
`endif

  `lw(R1, R4, `OFSW_HEX_CNT),
  `andi(R1, 1),
  `jz(12),

  `lw(R1, R4, `OFSW_BUF_IDX),
  `addi(R2, R1, `OFSB_BUF),
  `add(R2, R4),
  `lb(R3, R2, 0),
  `or(R3, R0),
  `sb(R3, R2, 0),
  `lb(R5, R4, `OFSB_CHECKSUM),
  `add(R5, R3),
  `sb(R5, R4, `OFSB_CHECKSUM),
  `addi(R1, R1, 1),
  `sw(R1, R4, `OFSW_BUF_IDX),
  `j(5),

`ifdef UNDEFINED
    else
    {
      s->buf[s->buf_idx] = c << 4;
    }
`endif

  `lw(R1, R4, `OFSW_BUF_IDX),
  `addi(R2, R1, `OFSB_BUF),
  `add(R2, R4),
  `sli(R0, 4),
  `sb(R0, R2, 0),

`ifdef UNDEFINED
    if (!--s->hexcnt)
    {
`endif

  `lw(R1, R4, `OFSW_HEX_CNT),
  `addi(R1, R1, -1),
  `sw(R1, R4, `OFSW_HEX_CNT),

  `jz(2),
  `pop(R5),
  `addi(PC, R5, 0),

`ifdef UNDEFINED
      if (s->state == SWAIT_LENGTH)
      {
        if (s->buf[0] > MAX_DATA_LEN)
        {
          error_fmt(s);
          return;
        }
        s->hexcnt = (/*address*/3 + /*data length*/s->buf[0] + /*checksum*/1) * 2;
        s->state = SWAIT_REST;
      }
`endif

  `lb(R1, R4, `OFSB_STATE),
  `cmpi(R1, `SWAIT_LENGTH),
  `jne(15),

  `lb(R1, R4, `OFSB_BUF),
  `cmpi(R1, `MAX_DATA_LEN),
  `jleu(5),
  `jal_abs(`ERROR_FMT), // error_fmt(s)
  `pop(R5),
  `addi(PC, R5, 0),

  `addi(R1, R1, 3 + 1), // += address length + checksum length
  `add(R1, R1),
  `sw(R1, R4, `OFSW_HEX_CNT),

  `li(R1, `SWAIT_REST),
  `sb(R1, R4, `OFSB_STATE),
  `pop(R5),
  `addi(PC, R5, 0),

`ifdef UNDEFINED
      else // if (state == SWAIT_REST)
      {
        if (s->checksum != 0)
        {
          error_checksum(s);
          return;
        }
        s->state = SWAIT_COLON;
        if (/*data length*/s->buf[0] != 0)
          store_data(s);
        else
          exec(s);
      }
    }
  }
}
`endif

  `lb(R1, R4, `OFSB_CHECKSUM),
  `cmpi(R1, 0),
  `je(5),
  `jal_abs(`ERROR_CHECKSUM), // error_checksum(s)
  `pop(R5),
  `addi(PC, R5, 0),

  `li(R1, `SWAIT_COLON),
  `sb(R1, R4, `OFSB_STATE),

  `lb(R1, R4, `OFSB_BUF),
  `cmpi(R1, 0),
  `je(4),
  `jal_abs(`STORE_DATA), // store_data(s)
  `j(3),
  `jal_abs(`EXEC), // exec(s)
  `pop(R5),
  `addi(PC, R5, 0)

//`endif // ROM_CODE
