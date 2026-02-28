/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

/*
 * How to compile:
 *
 *  gcc -std=c99 -O1 -Wall tst_sdc.c -o tst_sdc[.exe]
 *  tst_sdc[.exe] tst_sdc.bin >tst_sdc.lst
 *  bin2hex -in tst_sdc.bin -out tst_sdc.hex -pa 0x202580 -ep 0x806580
 */

#ifndef JUST_OPS

#define THIS_FILE "tst_sdc.c"

#include "asm.h"

#else

#include "hwregs.h"

#define START_SP   0x3E00
#define SECTOR_BUF START_SP

  /*
   * Set up a usable stack and a data area in one 16KB block (0x80).
   * Data space address range 0x0000 through 0x3FFF falls under mem selector 4.
   */
  li16(r0, START_SP),
  addi(sp, r0, 0),
  li(r1, 0x80),
  li(r0, 4),
  msr(r0, r1),

  jal_label(msg_end)
  const8x8('S','D',' ','c','a','r','d',' '),
  const8x8('v','i','e','w','e','r','.','\r'),
  const8x3('\n','\0','\0'),
label(msg_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Check for card
  li16(r4, SDCARD_BASE_ADDR + SDCARD_REG_STATUS),
  mrs(r0, r4),
  andi(r0, 1),
  jnz_label(got_card)
  jal_label(nocard_end)
  const8x8('N','o',' ','c','a','r','d','!'),
  const8x3('\r','\n','\0'),
label(nocard_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)
  j15_label(done)

label(got_card)

  jal_label(msg_help_end)
  const8x8('U','s','e',' ','k','e','y','s'),
  const8x8(' ','.',' ','a','n','d',' ',','),
  const8x8(' ','t','o',' ','a','d','v','a'),
  const8x8('n','c','e',' ','1',' ','s','e'),
  const8x8('c','t','o','r',' ','f','o','r'),
  const8x8('w','a','r','d',' ','o','r',' '),
  const8x8('b','a','c','k','w','a','r','d'),
  const8x8('.','\r','\n','U','s','e',' ','>'),
  const8x8(' ','a','n','d',' ','<',' ','t'),
  const8x8('o',' ','a','d','v','a','n','c'),
  const8x8('e',' ','0','x','1','0',' ','s'),
  const8x8('e','c','t','o','r','s',' ','f'),
  const8x8('o','r','w','a','r','d',' ','o'),
  const8x8('r',' ','b','a','c','k','w','a'),
  const8x8('r','d','.','\r','\n','U','s','e'),
  const8x8(' ','q',' ','t','o',' ','q','u'),
  const8x8('i','t','.','\r','\n','\0','\0','\0'),
label(msg_help_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  // Get card's capacity
  //
  // 32-bit LBA (capacity):
  //  31              16 15              0
  //   TGGGGGGGGGGMMMMM   MMMMMKKKKKKKKKKB
  //   1    10      5       5      10    1
  addi(r4, r4, SDCARD_REG_CAPACITY31_16 - SDCARD_REG_STATUS),
  mrs(r0, r4),
  cmp(r0, 32), // check bits 31...16 if there's 1GB or more
  jlu_label(capacity_mb)
  sri(r0, 5), // r0 = capacity in GB
  li(r4, 'G'),
  j_label(print_capacity)
label(capacity_mb)
  addi(r4, r4, SDCARD_REG_CAPACITY15_0 - SDCARD_REG_CAPACITY31_16),
  mrs(r1, r4),
  sli(r0, 5),
  sri(r1, 11),
  or(r0, r1), // r0 = capacity in MB
  li(r4, 'M'),

label(print_capacity)

  jal_label(uart_print_dec)
  mov(r0, r4),
  jal_label(uart_print_char)
  li(r0, 'B'),
  jal_label(uart_print_char)
  jal_label(uart_print_new_line)


  // Main loop

  addi(sp, sp, -4),
  li(r0, 0),
  sw(r0, sp, 2), // LBA31...16
  sw(r0, sp, 0), // LBA15...0

label(print_sector)

  // Print current sector LBA
  jal_label(lba_end)
  const8x8('L','B','A',':','0','x','\0','\0'),
label(lba_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)

  lw(r0, sp, 2), // LBA31...16
  jal_label(uart_print_4_hex_digits)
  lw(r0, sp, 0), // LBA15...0
  jal_label(uart_print_4_hex_digits)
  jal_label(uart_print_new_line)

  // Read and print current sector
  li16(r0, SECTOR_BUF),
  lw(r1, sp, 0), // LBA15...0
  lw(r2, sp, 2), // LBA31...16
  jal_label(read_sector)
  or(r0, r0),
  jz_label(read_success)
  mov(r4, r0),
  jal_label(err_end)
  const8x8('E','r','r',':','0','x','\0','\0'),
label(err_end)
  mov(r0, r5),
  jal_label(uart_print_pstr)
  mov(r0, r4),
  jal_label(uart_print_4_hex_digits)
  jal_label(uart_print_new_line)
  j_label(wait_for_input)

label(read_success)

  li16(r0, SECTOR_BUF),
  jal_label(uart_print_sector)

label(wait_for_input)

  // r0 in = 0 for waiting or 1 for no waiting
  // r0 out = char (or 0xFFFF if unavailable yet)
  li(r0, 0),
  jal_label(uart_get_char)

  cmpi(r0, ','),
  jne_label(try_comma)
  lw(r1, sp, 0), // LBA15...0
  lw(r2, sp, 2), // LBA31...16
  addi(r1, r1, -1),
  adcz(r2),
  addi(r2, r2, -1), // LBA -= 1
  sw(r1, sp, 0), // LBA15...0
  sw(r2, sp, 2), // LBA31...16
  j_label(print_sector)

label(try_comma)

  cmpi(r0, '.'),
  jne_label(try_less)
  lw(r1, sp, 0), // LBA15...0
  lw(r2, sp, 2), // LBA31...16
  addi(r1, r1, 1),
  adcz(r2), // LBA += 1
  sw(r1, sp, 0), // LBA15...0
  sw(r2, sp, 2), // LBA31...16
  j_label(print_sector)

label(try_less)

  cmpi(r0, '<'),
  jne_label(try_greater)
  lw(r1, sp, 0), // LBA15...0
  lw(r2, sp, 2), // LBA31...16
  addi(r1, r1, -16),
  adcz(r2),
  addi(r2, r2, -1), // LBA -= 16
  sw(r1, sp, 0), // LBA15...0
  sw(r2, sp, 2), // LBA31...16
  j_label(print_sector)

label(try_greater)

  cmpi(r0, '>'),
  jne_label(try_q)
  lw(r1, sp, 0), // LBA15...0
  lw(r2, sp, 2), // LBA31...16
  addi(r1, r1, 16),
  adcz(r2), // LBA += 16
  sw(r1, sp, 0), // LBA15...0
  sw(r2, sp, 2), // LBA31...16
  j_label(print_sector)

label(try_q)

  cmpi9(r0, 'q'),
  je_label(quit)
  j_label(wait_for_input)

label(quit)

  addi(sp, sp, 4),

label(done)

  // Go back to the boot loader
  j_abs(0),


// r0 = 16-bit value
label(uart_print_4_hex_digits)
  addi(sp, sp, -14),
  // 6-byte buffer at sp+8
  sw(r5, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

// r1 = value
  mov(r1, r0),
// r0 = buffer
  addi(r0, sp, 8),
// r2 in = right-justifying filler character, e.g. '0' or ' '
//         (0x12 -> "0012\0" or "  12\0") or
//         '\0' if no justification (0x12 -> "12\0")
// r2 out = number of chars stored, excluding NUL terminator
  li(r2, '0'),
  jal_label(u16toh)

  jal_label(uart_print_str)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r5, sp, 6),
  last(14),


// r0 = 16-bit value
label(uart_print_dec)
  addi(sp, sp, -14),
  // 6-byte buffer at sp+8
  sw(r5, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

// r1 = value
  mov(r1, r0),
// r0 = buffer
  addi(r0, sp, 8),
// r2 in = right-justifying filler character, e.g. '0' or ' '
//         (123 -> "00123\0" or "  123\0") or
//         '\0' if no justification (123 -> "123\0")
// r2 out = number of chars stored, excluding NUL terminator
  li(r2, 0),
  jal_label(u16toa)

  jal_label(uart_print_str)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r5, sp, 6),
  last(14),


// r0 = 12-bit value
label(uart_print_3_hex_digits)
  addi(sp, sp, -14),
  // 6-byte buffer at sp+8
  sw(r5, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

// r1 = value
  mov(r1, r0),
// r0 = buffer
  addi(r0, sp, 8),
// r2 in = right-justifying filler character, e.g. '0' or ' '
//         (0x12 -> "0012\0" or "  12\0") or
//         '\0' if no justification (0x12 -> "12\0")
// r2 out = number of chars stored, excluding NUL terminator
  li(r2, '0'),
  jal_label(u16toh)

  lb(r0, sp, 8 + 1),
  jal_label(uart_print_char)
  lb(r0, sp, 8 + 2),
  jal_label(uart_print_char)
  // Last digit is always going to be 0, drop it.
//  lb(r0, sp, 8 + 3),
//  jal_label(uart_print_char)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r5, sp, 6),
  last(14),


// r0 = buffer
// r1 = count
label(uart_print_hex_bytes)
  addi(sp, sp, -18),
  // 6-byte buffer at sp+12
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  mov(r4, r0),
  mov(r3, r1),

label(uart_print_hex_bytes_loop)
// r0 = buffer
  addi(r0, sp, 12),
// r1 = value
  lb(r1, r4, 0),
  addi(r4, r4, 1),
// r2 in = right-justifying filler character, e.g. '0' or ' '
//         (0x12 -> "0012\0" or "  12\0") or
//         '\0' if no justification (0x12 -> "12\0")
// r2 out = number of chars stored, excluding NUL terminator
  li(r2, '0'),
  jal_label(u16toh)

  lb(r0, sp, 12 + 2),
  jal_label(uart_print_char)
  lb(r0, sp, 12 + 3),
  jal_label(uart_print_char)

  addi(r3, r3, -1),
  jnz_label(uart_print_hex_bytes_loop)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(18),


// r0 = buffer
// r1 = count
label(uart_print_ascii)
  addi(sp, sp, -8),
  sw(r5, sp, 6),
  sw(r4, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  mov(r4, r0),

label(uart_print_ascii_loop)
  lb(r0, r4, 0),
  addi(r4, r4, 1),

  cmpi(r0, ' '),
  jlu_label(uart_print_ascii_filler)
  sxtb(r0),
  or(r0, r0),
  jns_label(uart_print_ascii_print)
label(uart_print_ascii_filler)
  li(r0, '.'), // substitute '.' for non-ASCII chars

label(uart_print_ascii_print)
  jal_label(uart_print_char)
  addi(r1, r1, -1),
  jnz_label(uart_print_ascii_loop)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r4, sp, 4),
  lw(r5, sp, 6),
  last(8),


// r0 = buffer
label(uart_print_sector)
  addi(sp, sp, -14),
  // cnt at sp + 12
  sw(r5, sp, 10),
  sw(r4, sp, 8),
  sw(r3, sp, 6),
  sw(r2, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0), // buffer

  li(r5, 24),
  sw(r5, sp, 12), // cnt
  li(r2, 0), // ofs16
  li16(r3, 0x180), // ofs8
  li(r4, 0), // third

label(uart_print_sector_loop)

  mov(r0, r2), // ofs16
  jal_label(uart_print_3_hex_digits)
  jal_label(uart_print_space)

  lw(r5, sp, 0), // buffer
  add(r0, r5), // buffer + ofs16
  li(r1, 8),
  jal_label(uart_print_hex_bytes)
  jal_label(uart_print_space)
  addi(r0, r0, 8),
  jal_label(uart_print_hex_bytes)
  jal_label(uart_print_space)
  addi(r0, r0, -8),
  li(r1, 16),
  jal_label(uart_print_ascii)
#if 0
  jal_label(uart_print_space)
#else
  li(r0, '|'),
  jal_label(uart_print_char)
#endif
  addi(r2, r2, 16), // ofs16 += 16

  or(r4, r4), // third
  jnz_label(uart_print_sector_8)

#if 01
  li(r0, 16),
label(uart_print_sector_third_spaces)
  jal_label(uart_print_space)
  addi(r0, r0, -1),
  jnz_label(uart_print_sector_third_spaces)
#endif
  mov(r0, r3), // ofs8
  jal_label(uart_print_3_hex_digits)
  j_label(uart_print_sector_third)

label(uart_print_sector_8)

  lw(r5, sp, 0), // buffer
  mov(r0, r3), // ofs8
  add(r0, r5), // buffer + ofs8
  li(r1, 8),
  jal_label(uart_print_hex_bytes)
  jal_label(uart_print_space)

  jal_label(uart_print_ascii)
  jal_label(uart_print_space)
  addi(r3, r3, 8), // ofs8 += 8

label(uart_print_sector_third)

  addi(r4, r4, 1), // ++third
  cmpi(r4, 3),
  jlu_label(uart_print_sector_new_line)
  li(r4, 0), // third = 0

label(uart_print_sector_new_line)

  jal_label(uart_print_new_line)

  lw(r5, sp, 12), // cnt
  addi(r5, r5, -1),
  sw(r5, sp, 12),
  jnz_label(uart_print_sector_loop)

  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(14),


// r0 in = buffer
// r0 out = error code
// r1 in = LBA15...0
// r2 in = LBA31...16
label(read_sector)
  addi(sp, sp, -8),
  sw(r4, sp, 6),
  sw(r3, sp, 4),
  sw(r2, sp, 2),
  sw(r1, sp, 0),

  // Wait for card's readiness.
  li16(r4, SDCARD_BASE_ADDR + SDCARD_REG_STATUS),
label(read_sector_wait4ready)
  mrs(r3, r4),
  andi(r3, 1),
  jz_label(read_sector_wait4ready)

  // Set block/sector address (LBA).
  addi(r4, r4, SDCARD_REG_ADDR15_0 - SDCARD_REG_STATUS),
  msr(r4, r1),
  addi(r4, r4, SDCARD_REG_ADDR31_16 - SDCARD_REG_ADDR15_0),
  msr(r4, r2),

  // Initiate block/sector read.
  addi(r4, r4, SDCARD_REG_CMD - SDCARD_REG_ADDR31_16),
  li(r3, 0),
  msr(r4, r3),

  // Receive 512 data bytes.
  addi(r4, r4, SDCARD_REG_STATUS - SDCARD_REG_CMD),
  addi(r3, r4, SDCARD_REG_DATA - SDCARD_REG_STATUS),
  li16(r2, 512),
  /*
   * First byte is a special case as we may get
   * an error instead of data.
   */
label(read_sector_wait4byte_or_error)
  mrs(r1, r4),
  andi(r1, 3), // data byte is ready or card is ready?
  jz_label(read_sector_wait4byte_or_error) // loop while none ready
  andi(r1, 2),
  jnz_label(read_sector_after_1st_byte) // get more bytes if byte ready
  // Card ready, get error code.
  addi(r4, r4, SDCARD_REG_ERROR - SDCARD_REG_STATUS),
  mrs(r0, r4),
  j_label(read_sector_done)
  // Normal byte reads follow after 1st byte.
label(read_sector_wait4byte)
  mrs(r1, r4),
  andi(r1, 2),
  jz_label(read_sector_wait4byte)
label(read_sector_after_1st_byte)
  mrs(r1, r3),
  sb(r1, r0, 0),
  addi(r0, r0, 1),
  addi(r2, r2, -1),
  jnz_label(read_sector_wait4byte)

  // Receive 2 more bytes of CRC.
  li(r2, 2),
label(read_sector_wait4crc)
  mrs(r1, r4),
  andi(r1, 2),
  jz_label(read_sector_wait4crc)
  mrs(r1, r3),
  addi(r2, r2, -1),
  jnz_label(read_sector_wait4crc)

  li(r0, 0), // success

label(read_sector_done)
  lw(r1, sp, 0),
  lw(r2, sp, 2),
  lw(r3, sp, 4),
  lw(r4, sp, 6),
  last(8),

#include "inc/u16toa.h"
#include "inc/u16toh.h"
#include "inc/uart_print_char.h"
#include "inc/uart_print_str.h"
#include "inc/uart_print_pstr.h"
#include "inc/uart_print_new_line.h"
#include "inc/uart_print_space.h"
#include "inc/uart_get_char.h"

#if 0
void print_sector(char* buf)
{
  int third = 0, ofs16 = 0, ofs8 = 0x180;
  for (int repeats = 0; repeats < 24; repeats++)
  {
    print_hex(ofs16); print_space();

    print_hex_bytes(buf + ofs16, 16); print_space();
    print_ascii(buf + ofs16, 16); print_space();

    ofs16 += 0x10;

    if (third == 0)
    {
      print_hex(ofs8);
    }
    else
    {
      print_hex_bytes(buf + ofs8, 8); print_space();
      print_ascii(buf + ofs8, 8); print_space();
      ofs8 += 8;
    }

    if (++third >= 3)
      third = 0;

    new_line();
  }
}
#endif

/*

Possible 512-byte sector/block layouts

================================================================================
24x16 + 8x16 (or + 16x8):
00 33C08ED0BC007C8E C08ED8BE007CBF00 3.....|......|..|                18
01 06B90002FCF3A450 681C06CBFBB90400 .......Ph.......|206C6F6164696E67  loading
02 BDBE07807E00007C 0B0F850E0183C510 ....~..|........|206F706572617469  operati
03 E2F1CD1888560055 C6461105C6461000 .....V.U.F...F..|                19
04 B441BBAA55CD135D 720F81FB55AA7509 .A..U..]r...U.u.|6E67207379737465 ng syste
05 F7C101007403FE46 106660807E100074 ....t..F.f`.~..t|6D004D697373696E m.Missin
06 2666680000000066 FF76086800006800 &fh....f.v.h..h.|                1A
07 7C680100681000B4 428A56008BF4CD13 |h..h...B.V.....|67206F7065726174 g operat
08 9F83C4109EEB14B8 0102BB007C8A5600 ............|.V.|696E672073797374 ing syst
09 8A76018A4E028A6E 03CD136661731CFE .v..N..n...fas..|                1B
0A 4E11750C807E0080 0F848A00B280EB84 N.u..~..........|656D000000637B9A em...c{.
0B 5532E48A5600CD13 5DEB9E813EFE7D55 U2..V...]...>.}U|E61D25C700000020 ..%....
0C AA756EFF7600E88D 007517FAB0D1E664 .un.v....u.....d|                1C
0D E88300B0DFE660E8 7C00B0FFE664E875 ......`.|....d.u|21000CFEFFFF0008 !.......
0E 00FBB800BBCD1A66 23C0753B6681FB54 .......f#.u;f..T|00000068BA030000 ...h....
0F 435041753281F902 01722C666807BB00 CPAu2....r,fh...|                1D
10 0066680002000066 6808000000665366 .fh....fh....fSf|0000000000000000 ........
11 5366556668000000 006668007C000066 SfUfh....fh.|..f|0000000000000000 ........
12 6168000007CD1A5A 32F6EA007C0000CD ah.....Z2...|...|                1E
13 18A0B707EB08A0B6 07EB03A0B50732E4 ..............2.|0000000000000000 ........
14 0500078BF0AC3C00 7409BB0700B40ECD ......<.t.......|0000000000000000 ........
15 10EBF2F4EBFD2BC9 E464EB002402E0F8 ......+..d..$...|                1F
16 2402C3496E76616C 6964207061727469 $..Invalid parti|0000000000000000 ........
17 74696F6E20746162 6C65004572726F72 tion table.Error|00000000000055AA ......U.
================================================================================
22x24:
000 00112233445566778899AABBCCDDEEFF0011223344556677 0123456789ABCDEF01234567
018 8899AABBCCDDEEFF00112233445566778899AABBCCDDEEFF 89ABCDEF0123456789ABCDEF
030 00112233445566778899AABBCCDDEEFF0011223344556677 0123456789ABCDEF01234567
048 8899AABBCCDDEEFF00112233445566778899AABBCCDDEEFF 89ABCDEF0123456789ABCDEF
...
1B0 00112233445566778899AABBCCDDEEFF0011223344556677 0123456789ABCDEF01234567
1C8 8899AABBCCDDEEFF00112233445566778899AABBCCDDEEFF 89ABCDEF0123456789ABCDEF
1E0 00112233445566778899AABBCCDDEEFF0011223344556677 0123456789ABCDEF01234567
1F8 8899AABBCCDDEEFF                                 89ABCDEF
================================================================================
8x64:
0/8 00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
    00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
1/9 11111111 11111111 11111111 11111111 11111111 11111111 11111111 11111111
    11111111 11111111 11111111 11111111 11111111 11111111 11111111 11111111
2/A 22222222 22222222 22222222 22222222 22222222 22222222 22222222 22222222
    22222222 22222222 22222222 22222222 22222222 22222222 22222222 22222222
3/B 33333333 33333333 33333333 33333333 33333333 33333333 33333333 33333333
    33333333 33333333 33333333 33333333 33333333 33333333 33333333 33333333
4/C 44444444 44444444 44444444 44444444 44444444 44444444 44444444 44444444
    44444444 44444444 44444444 44444444 44444444 44444444 44444444 44444444
5/D 55555555 55555555 55555555 55555555 55555555 55555555 55555555 55555555
    55555555 55555555 55555555 55555555 55555555 55555555 55555555 55555555
6/E 66666666 66666666 66666666 66666666 66666666 66666666 66666666 66666666
    66666666 66666666 66666666 66666666 66666666 66666666 66666666 66666666
7/F 77777777 77777777 77777777 77777777 77777777 77777777 77777777 77777777
    77777777 77777777 77777777 77777777 77777777 77777777 77777777 77777777
   򑕫򑽅 򒤟򓋹 򓳓篈築 篊篋篍篎 򎐩򎸃 򏟝򐆷 򐮑笰笲 笴笵笶笷
    00000000 00000000 00000000 00000000 00000000 00000000 00000000 00000000
    11111111 11111111 11111111 11111111 11111111 11111111 11111111 11111111
    22222222 22222222 22222222 22222222 22222222 22222222 22222222 22222222
    33333333 33333333 33333333 33333333 33333333 33333333 33333333 33333333
    44444444 44444444 44444444 44444444 44444444 44444444 44444444 44444444
    55555555 55555555 55555555 55555555 55555555 55555555 55555555 55555555
    66666666 66666666 66666666 66666666 66666666 66666666 66666666 66666666
    77777777 77777777 77777777 77777777 77777777 77777777 77777777 77777777
================================================================================
3x22x8:
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 180
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 100                       0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
080                       0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567
0011223344556677 01234567 0011223344556677 01234567

*/

#endif // #endif of #ifndef JUST_OPS
