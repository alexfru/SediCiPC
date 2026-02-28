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
// binary search-based (~1300 bytes shorter than hash table-based variant)
label(cp2fnt)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r4, sp, 6),
  sw(r3, sp, 4),
  sw(r2, sp, 2),
  sw(r1, sp, 0),

  cmpi9(r0, 128),
  jlu_label(cp2fnt_done) // ASCII

  add(r0, r0),
  jc_label(cp2fnt_not_found) // code point >= U+8000

  // r0 = key/cp
  // r1 = base
  larpc15_label(r1, cp2fnt_tab1)
  // r2 = ecount
  li16(r2, cp2fnt_tab1_end - cp2fnt_tab1),

label(cp2fnt_repeat)
    // r3 = mid = ecount >> 1;
    mov(r3, r2),
    sri(r3, 1),
    // r4 = p = (char*)base + mid * esize;
    mov(r4, r1),
    sac(r4, r3, 1),

    // r5 = *p
    lwp(r5, r4),
    add(r5, r5), // get rid of bit 15, containing bit 8 of font index
    cmp(r5, r0),
    jlu_label(cp2fnt_right_half)

    je_label(cp2fnt_found)
    // r0=key < r5=*p
    // ecount = mid;
    addi(r2, r3, 0),
    jnz_label(cp2fnt_repeat)
    j_label(cp2fnt_not_found)

label(cp2fnt_right_half)
    // r5=*p < r0=key
    // base = p + esize;
    // ecount -= mid + 1;
    addi(r1, r4, 2),
    stc(),
    sbb(r2, r3),
    jnz_label(cp2fnt_repeat)

  // not found
label(cp2fnt_not_found)
  li16(r0, 0x1FF), // last char of font is U+FFFD
  j_label(cp2fnt_done)

  // found
label(cp2fnt_found)
  lwp(r5, r4), // r5 has bit 8 of font index

  larpc_label(r1, cp2fnt_tab1)
  sub(r4, r1),
  sri(r4, 1),
  larpc15_label(r1, cp2fnt_tab2)
  add(r1, r4),

  lbp(r0, r1), // r0 has bits 7 through 0 of font index
  sri(r5, 15),
  sac(r0, r5, 8), // r0 = 9-bit font index

label(cp2fnt_done)
  lw(r1, sp, 0),
  lw(r2, sp, 2),
  lw(r3, sp, 4),
  lw(r4, sp, 6),
  lw(r5, sp, 8),
  last(10),

#if 0
void* bsearch(void* key, void* base, unsigned ecount, unsigned esize, int (*fcmp)(void*, void*))
{
  while (ecount)
  {
    unsigned mid = ecount >> 1;
    char* p = (char*)base + mid * esize;
    int t = fcmp(key, p);

    if (!t)
    {
      return p;
    }
    else if (t < 0)
    {
      ecount = mid;
    }
    else // if (t > 0)
    {
      base = p + esize;
      ecount -= mid + 1;
    }
  }

  return 0;
}
#endif

label(cp2fnt_tab1)
#define CDPT(x)
#define FIDX(x)
#define CPFI(x) const16(x)
#define DX(x)
#undef MODULE
#define MODULE cp2fnt_tab1
#include "512_8_bold.tab"
,
label(cp2fnt_tab1_end)
#undef MODULE
#define MODULE cp2fnt
#undef CDPT
#undef FIDX
#undef CPFI
#undef DX

label(cp2fnt_tab2)
#define DXPAIR(x) const16(x)
#undef MODULE
#define MODULE cp2fnt_tab2
#include "512_8_bold.tab"
,
label(cp2fnt_tab2_end)
#undef MODULE
#define MODULE cp2fnt
#undef DXPAIR

#undef MODULE
