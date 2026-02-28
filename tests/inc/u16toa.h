/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE u16toa

// 16-bit binary to decimal ASCIIZ conversion subroutine: 
// r0 = buffer
// r1 = value
// r2 in = right-justifying filler character, e.g. '0' or ' '
//         (123 -> "00123\0" or "  123\0") or
//         '\0' if no justification (123 -> "123\0")
// r2 out = number of chars stored, excluding NUL terminator
label(u16toa_subs)
  const16x4(10000, 1000, 100, 10), // subtrahends
  const16(0),

label(u16toa)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r4, sp, 6),
  sw(r3, sp, 4),
  sw(r1, sp, 2),
  sw(r0, sp, 0),

  mov(r3, r1),
  larpc_label(r1, u16toa_subs) // address of first subtrahend

  // optional right justification...

label(u16toa_1)
    lwp(r4, r1),
    cmp(r3, r4),
    jgeu_label(u16toa_3)

    or(r2, r2),
    jz_label(u16toa_2)

    sb(r2, r0, 0),
    addi(r0, r0, 1),

label(u16toa_2)
    addi(r1, r1, 2),
    j_label(u16toa_1)

  // digits other than the least significant one...

label(u16toa_3)
    lwp(r4, r1),
    or(r4, r4),
    jz_label(u16toa_5)

    li(r5, -1), // current digit
label(u16toa_4)
      addi(r5, r5, 1),
      csub34(),
      jnc_label(u16toa_4)

    addi(r5, r5, '0'),
    sb(r5, r0, 0),
    addi(r0, r0, 1),

    addi(r1, r1, 2),
    j_label(u16toa_3)

  // least significant digit...

label(u16toa_5)
  addi(r3, r3, '0'),
  sb(r3, r0, 0),
  addi(r0, r0, 1),

  // trailing NUL...

  li(r3, 0),
  sb(r3, r0, 0),

  // count of chars excluding terminating NUL...

  mov(r2, r0),
  lw(r0, sp, 0),
  sub(r2, r0),

  lw(r1, sp, 2),
  lw(r3, sp, 4),
  lw(r4, sp, 6),
  lw(r5, sp, 8),
  last(10),

#if 0
size_t u16toa(char* buf, unsigned val, int rj_filler)
{
  unsigned subs[] = { 10000, 1000, 100, 10, 0 }, *ps = subs;
  char* buf0 = buf;

  while (val < *ps)
  {
    if (rj_filler)
      *buf++ = rj_filler;
    ps++;
  }

  while (*ps)
  {
    unsigned digit = 0;
    while (val >= *ps)
    {
      val -= *ps;
      digit++;
    }

    *buf++ = digit + '0';
    ps++;
  }

  *buf++ = val + '0';
  *buf = '\0';

  return buf - buf0;
}
#endif

#undef MODULE
