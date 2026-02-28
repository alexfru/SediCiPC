/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE cp2fnt

// r0 in = 16-bit code point (effectively, UCS2)
// r0 out = 9-bit index into font of 512 chars
//          (511 if code point not found in font)
//
// hash table-based (~830 bytes longer than binary search-based variant)
label(cp2fnt)
  addi(sp, sp, -8),
  sw(r5, sp, 6),
  sw(r3, sp, 4),
  sw(r2, sp, 2),
  sw(r1, sp, 0),

  cmpi9(r0, 128),
  jlu_label(cp2fnt_done) // ASCII

  larpc15_label(r1, cp2fnt_hashtab)
  mov(r2, r0),
  zxtb(r2), // bucket number (AKA hash)
  add(r2, r2),
  sac(r2, r2, 1), // bucket number * 6
  sac(r1, r2, 1), // bucket's address within hash table

  sri(r0, 8),
  sli(r0, 8), // zero bits 7...0 of code point

  li16(r2, 0x7F00 + RQ(cp2fnt_hashtab_end - cp2fnt_hashtab == 256 * 6)),

  // 6 slots per bucket to check
  lwp(r3, r1), // load slot
  and(r3, r2), // isolate bits 15...8 of code point
  cmp(r3, r0), // compare bits 15...8 of code point
  je_label(cp2fnt_found)

  addi(r1, r1, 2), // advance to next slot
  lwp(r3, r1), // load slot
  and(r3, r2), // isolate bits 15...8 of code point
  cmp(r3, r0), // compare bits 15...8 of code point
  je_label(cp2fnt_found)

  addi(r1, r1, 2), // advance to next slot
  lwp(r3, r1), // load slot
  and(r3, r2), // isolate bits 15...8 of code point
  cmp(r3, r0), // compare bits 15...8 of code point
  je_label(cp2fnt_found)

  addi(r1, r1, 2), // advance to next slot
  lwp(r3, r1), // load slot
  and(r3, r2), // isolate bits 15...8 of code point
  cmp(r3, r0), // compare bits 15...8 of code point
  je_label(cp2fnt_found)

  addi(r1, r1, 2), // advance to next slot
  lwp(r3, r1), // load slot
  and(r3, r2), // isolate bits 15...8 of code point
  cmp(r3, r0), // compare bits 15...8 of code point
  je_label(cp2fnt_found)

  addi(r1, r1, 2), // advance to next slot
  lwp(r3, r1), // load slot
  and(r3, r2), // isolate bits 15...8 of code point
  cmp(r3, r0), // compare bits 15...8 of code point
  je_label(cp2fnt_found)

  // not found
  li16(r0, 0x1FF), // last char of font is U+FFFD
  j_label(cp2fnt_done)

  // found
label(cp2fnt_found)
  lwp(r0, r1), // load slot
  andi16(r0, 0x80FF), // isolate 9-bit font index
  jns_label(cp2fnt_done)
  addu(r0, 0x81 << 1),

label(cp2fnt_done)
  lw(r1, sp, 0),
  lw(r2, sp, 2),
  lw(r3, sp, 4),
  lw(r5, sp, 6),
  last(8),

label(cp2fnt_hashtab)
#undef MODULE
#define MODULE cp2fnt_hashtab
#define HTVAL(x) const16(x)
#include "512_8_bold.hsh"
,
label(cp2fnt_hashtab_end)
#undef MODULE
#define MODULE cp2fnt
#undef HTVAL

#undef MODULE
