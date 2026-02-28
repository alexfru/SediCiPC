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
 * C pseudocode, to be translated into assembly language.
 */

#include <stdio.h>

typedef unsigned char uchar;
typedef unsigned uint;

// :LLAAAAAADD*CC
typedef enum
{
  /*0*/ SWAIT_COLON,
  /*1*/ SWAIT_LENGTH,
  /*2*/ SWAIT_REST
} tFSMState;

typedef struct
{
  /*+00*/ uchar state; // tFSMState
  /*+01*/ uchar err;
  /*+02*/ uchar got_data;
  /*+03*/ uchar checksum;
  /*+04*/ uint hexcnt;
  /*+06*/ uint buf_idx;
#define ADDR_LEN 3
#define MAX_DATA_LEN 16
#define MAX_BUF_LEN (/*data length*/1 + ADDR_LEN + MAX_DATA_LEN + /*checksum*/1)
  /*+08*/ uchar buf[MAX_BUF_LEN];
  /*+1D*/
} tState;

void error_fmt(tState *s)
{
  printf("\nERR:FMT\n");
  s->err = 1;
  s->state = SWAIT_COLON;
}

void error_checksum(tState *s)
{
  printf("\nERR:CHKSUM\n");
  s->err = 1;
  s->state = SWAIT_COLON;
}

void store_data(tState *s)
{
  s->got_data = 1;
  // TBD!!! logic
  // TBD!!! check addr
}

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

void process_char(tState *s, uchar ch)
{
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
  else
  {
    uint c;
    if ((uint)ch - 'a' <= 'z' - 'a')
      ch -= 'a' - 'A';
    if (ch >= '0' && ch <= '9')
      c = ch - '0';
    else if (ch >= 'A' && ch <= 'F')
      c = ch - ('A' - 10);
    else
    {
      error_fmt(s);
      if (ch == ':')
        goto lcolon;
      else
        return;
    }

    if (s->hexcnt & 1)
    {
      s->buf[s->buf_idx] |= c;
      s->checksum += s->buf[s->buf_idx++];
    }
    else
    {
      s->buf[s->buf_idx] = c << 4;
    }

    if (!--s->hexcnt)
    {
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

int main(void)
{
  tState s = { 0 };
  char *p = ":1020258000A001A1009800A508A01EE414D854685A\n"
            ":1020259069732077696C6C207475726E20616C6C25\n"
            ":102025A0204C454473206F6E206F72206F66662E1C\n"
            ":102025B02E2E0D0A00009DE213D800A009A01FE4D2\n"
            ":102025C08FE71EE4803F0000E7E7E7E302A415A4BD\n"
            ":102025D09FE0021841FFFF84E3E39EE0E3E7809E53\n"
            ":102025E07A9B0477026700631DE4E0E017E001E1D5\n"
            ":102025F0818400D4D59EE5BF00230227043786BB03\n"
            ":008065809B\n";
  while (*p != '\0')
  {
    printf("%c", *p);
    process_char(&s, *p++);
  }
  printf("\n");
  return 0;
}
