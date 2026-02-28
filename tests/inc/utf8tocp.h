/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE utf8tocp

// ins:
//   r3 = byte buffer
//   r4 = buffer size
// outs:
//   r0 = code point's 16 least significant bits
//   r1 = code point's 16 most significant bits
//   r2 = number of consumed bytes (bits 2...0) and
//        error code (bits 4...3: 0=OK,
//        1=insufficient bytes, 2=corrupted data)
label(utf8tocp)
  addi(sp, sp, -6),
  sw(r5, sp, 4),
  sw(r4, sp, 2),
  sw(r3, sp, 0),

  li(r0, 0),
  li(r1, 0),

  li(r2, 0),
  or(r4, r4),
  jz_label(utf8tocp_short)

  lb(r0, r3, 0),
  li(r2, 1),
  mov(r5, r0),
  sli(r5, 8),
  jns8_label(utf8tocp_done) // done if ASCII

  // Must be multiple bytes
  sri(r5, 8 + 3),
  cmpi(r5, 0x1E),
  je_label(utf8tocp_4bytes)
  sri(r5, 1),
  cmpi(r5, 0x0E),
  je_label(utf8tocp_3bytes)
  sri(r5, 1),
  cmpi(r5, 0x06),
  je_label(utf8tocp_2bytes)
  // fall through
label(utf8tocp_corrupted)
  ori(r2, 16), // error: data corrupted
  j_label(utf8tocp_done)

label(utf8tocp_short)
  ori(r2, 8),  // error: insufficient bytes
  j_label(utf8tocp_done)


label(utf8tocp_2bytes)
  cmpi(r4, 2),
  jlu_label(utf8tocp_short)

  lb(r1, r3, 1),
  addi(r2, r2, 1),
  mov(r5, r1),
  sri(r5, 6),
  cmpi(r5, 2),
  jne_label(utf8tocp_corrupted)
  addu(r1, -1), // bit7 = bit6 = 0
  andi(r0, 0x1F),
  sli(r0, 6),
  or(r0, r1),

  li(r1, 0),
  j_label(utf8tocp_done)

label(utf8tocp_3bytes)
  cmpi(r4, 3),
  mov(r2, r4),
  jlu_label(utf8tocp_short)

  lb(r1, r3, 1),
  li(r2, 2),
  mov(r5, r1),
  sri(r5, 6),
  cmpi(r5, 2),
  jne_label(utf8tocp_corrupted)
  addu(r1, -1), // bit7 = bit6 = 0
  andi(r0, 0x0F),
  sli(r0, 6),
  or(r0, r1),

  lb(r1, r3, 2),
  addi(r2, r2, 1),
  mov(r5, r1),
  sri(r5, 6),
  cmpi(r5, 2),
  jne_label(utf8tocp_corrupted)
  addu(r1, -1), // bit7 = bit6 = 0
  sli(r0, 6),
  or(r0, r1),

  li(r1, 0),
  j_label(utf8tocp_done)

label(utf8tocp_4bytes)
  cmpi(r4, 4),
  mov(r2, r4),
  jlu_label(utf8tocp_short)

  lb(r1, r3, 1),
  li(r2, 2),
  mov(r5, r1),
  sri(r5, 6),
  cmpi(r5, 2),
  jne_label(utf8tocp_corrupted)
  addu(r1, -1), // bit7 = bit6 = 0
  andi(r0, 0x07),
  sli(r0, 2),
  mov(r5, r1),
  sri(r5, 4),
  or(r0, r5),

  lb(r4, r3, 2),
  addi(r2, r2, 1),
  mov(r5, r4),
  sri(r5, 6),
  cmpi(r5, 2),
  jne_label(utf8tocp_corrupted)
  addu(r4, -1), // bit7 = bit6 = 0
  sli(r1, 6),
  or(r1, r4),

  lb(r4, r3, 3),
  addi(r2, r2, 1),
  mov(r5, r4),
  sri(r5, 6),
  cmpi(r5, 2),
  jne8_label(utf8tocp_corrupted)
  addu(r4, -1), // bit7 = bit6 = 0
  sli(r1, 6),
  or(r4, r1),

  mov(r1, r0),
  mov(r0, r4),

  // Last valid code point is U+10FFFF
  cmpi(r1, 0x10),
  jgu8_label(utf8tocp_corrupted)

  li(r2, 4),

label(utf8tocp_done)

  lw(r3, sp, 0),
  lw(r4, sp, 2),
  lw(r5, sp, 4),
  last(6),

#if 0
// approximated prototype
ulong utf8_2cp(const void* s, size_t sz, size_t* sz_consumed)
{
  const uchar* p = s;

  if (sz < 1)
    goto lerr;

  if (p[0] < 0x80)
  {
    *sz_consumed = 1;
    return p[0];
  }
  else if (p[0] >> 5 == 6)
  {
    if (sz < 2 || p[1] >> 6 != 2)
      goto lerr;
    *sz_consumed = 2;
    return ((p[0] & 0x1F) << 6) | (p[1] & 0x3F);
  }
  else if (p[0] >> 4 == 0xE)
  {
    if (sz < 3 || p[1] >> 6 != 2 || p[2] >> 6 != 2)
      goto lerr;
    *sz_consumed = 3;
    return ((p[0] & 0xFU) << 12) | ((p[1] & 0x3F) << 6) | (p[2] & 0x3F);
  }
  else
  {
    ulong cp;
    if (sz < 4 || p[0] >> 3 != 0x1E ||
        p[1] >> 6 != 2 || p[2] >> 6 != 2 || p[3] >> 6 != 2)
      goto lerr;
    cp = ((p[0] & 7UL) << 18) | ((p[1] & 0x3F) << 12) |
         ((p[2] & 0x3F) << 6) | (p[3] & 0x3F);
    if (cp > 0x10FFFF)
      goto lerr;
    *sz_consumed = 4;
    return cp;
  }

lerr:
  *sz_consumed = 0;
  return 0xFFFD;
}
#endif

#undef MODULE
