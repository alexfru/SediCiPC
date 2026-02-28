/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE u16toh

// 16-bit binary to hexadecimal ASCIIZ conversion subroutine: 
// r0 = buffer
// r1 = value
// r2 in = right-justifying filler character, e.g. '0' or ' '
//         (0x12 -> "0012\0" or "  12\0") or
//         '\0' if no justification (0x12 -> "12\0")
// r2 out = number of chars stored, excluding NUL terminator
label(u16toh)
  addi(sp, sp, -6),
  sw(r4, sp, 4),
  sw(r3, sp, 2),
  sw(r0, sp, 0),

  li(r3, 3),
  li16(r4, 0xFFF),

  // optional right justification...

label(u16toh_1)
    cmp(r1, r4),
    jgu_label(u16toh_3)
    or(r3, r3),
    jz_label(u16toh_3)

    or(r2, r2),
    jz_label(u16toh_2)

    sb(r2, r0, 0),
    addi(r0, r0, 1),

label(u16toh_2)
    sli(r1, 4),
    addi(r3, r3, -1),
    j_label(u16toh_1)

  // digits other than the leading zeros...

label(u16toh_3)
    rli(r1, 4),
    mov(r4, r1),
    andi(r4, 0xF),

    cmpi(r4, 10),
    jgeu_label(u16toh_4)
    addi(r4, r4, -7),
label(u16toh_4)
    addi(r4, r4, 'A' - 10),

    sb(r4, r0, 0),
    addi(r0, r0, 1),

    addi(r3, r3, -1),
    jns_label(u16toh_3)

  // trailing NUL...

  li(r4, 0),
  sb(r4, r0, 0),

  // count of chars excluding terminating NUL...

  mov(r2, r0),
  lw(r0, sp, 0),
  sub(r2, r0),

  lw(r3, sp, 2),
  lw(r4, sp, 4),
  last(6),

#if 0
unsigned rot16_lft4(unsigned val)
{
  return ((val & 0xFFF) << 4) | ((val >> 12) & 0xF);
}

size_t u16toh(char* buf, unsigned val, int rj_filler)
{
  static const char tab[16] = "0123456789ABCDEF";
  char* buf0 = buf;
  unsigned i;

  i = 3;
  while (val <= 0xFFF && i)
  {
    val <<= 4;
    if (rj_filler)
      *buf++ = rj_filler;
    i--;
  }

  do
  {
    val = rot16_lft4(val);
    *buf++ = tab[val & 0xF];
  } while (i--);

  *buf = '\0';

  return buf - buf0;
}
#endif

#undef MODULE
