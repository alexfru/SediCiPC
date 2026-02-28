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
 * Converter from binary files with machine code to UART-bootable hex files.
 */

#include <limits.h>
#include <string.h>
#include <stdlib.h>
#include <stdio.h>

#define STATIC_ASSERT(x) extern char StAtIcAsSeRt[(x) ? 1 : -1]

STATIC_ASSERT(CHAR_BIT == 8);

typedef unsigned char uchar;
typedef unsigned short ushort;
typedef unsigned uint;
typedef unsigned long ulong;

#define ADDR_LEN 3
#define MAX_DATA_LEN 16

int main(int argc, char* argv[])
{
  int i, err = EXIT_FAILURE;
  FILE *fin = NULL, *fout = NULL;
  const char *nin = NULL, *nout = NULL, *phys_addr = NULL, *entry_point = NULL;
  ulong pa = 0, ep = 0;
  uchar chksum;

  if (argc <= 1 || !strcmp(argv[1], "--help"))
  {
lusage:
    fprintf(stderr,
            "Usage:\n"
            "  bin2hex [-in bin_file] [-pa phys_addr] "
            "[-ep entry_point] <-out hex_file>\n");
    goto lend;
  }

  for (i = 1; i < argc; i++)
  {
    int theres_more = (i + 1 < argc);
    if (!strcmp(argv[i], "-in"))
    {
      if (!theres_more)
        goto lusage;
      nin = argv[++i];
    }
    else if (!strcmp(argv[i], "-out"))
    {
      if (!theres_more)
        goto lusage;
      nout = argv[++i];
    }
    else if (!strcmp(argv[i], "-pa"))
    {
      if (!theres_more)
        goto lusage;
      phys_addr = argv[++i];
    }
    else if (!strcmp(argv[i], "-ep"))
    {
      if (!theres_more)
        goto lusage;
      entry_point = argv[++i];
    }
    else
      goto lusage;
  }

  if (!nout)
    goto lusage;
  if (!nin && !entry_point)
    goto lusage;

  if (phys_addr)
  {
    char* endptr;
    errno = 0;
    pa = strtoul(phys_addr, &endptr, /*base*/0);
    if (errno || endptr == phys_addr || *endptr != '\0' ||
        (pa >> 8 * ADDR_LEN))
    {
      fprintf(stderr, "Bad phys_addr (%s).\n", phys_addr);
      goto lend;
    }
  }

  if (entry_point)
  {
    char* endptr;
    errno = 0;
    ep = strtoul(entry_point, &endptr, /*base*/0);
    if (errno || endptr == entry_point || *endptr != '\0' ||
        (ep >> 8 * ADDR_LEN))
    {
      fprintf(stderr, "Bad entry_point (%s).\n", entry_point);
      goto lend;
    }
  }

  if (nin)
    if (!(fin = fopen(nin, "rb")))
    {
      fprintf(stderr, "Can't open file \"%s\".\n", nin);
      goto lend;
    }

  if (nout)
    if (!(fout = fopen(nout, "w")))
    {
      fprintf(stderr, "Can't create file \"%s\".\n", nout);
      goto lend;
    }

  for (;;)
  {
    uchar buf[MAX_DATA_LEN];
    size_t i, sz = fread(buf, 1, MAX_DATA_LEN, fin);
    if (!sz)
      break;
    chksum = -(sz + pa + (pa >> 8) + (pa >> 16));
    fprintf(fout, ":%02X%06lX", (uint)sz, pa);
    for (i = 0; i < sz; i++)
    {
      fprintf(fout, "%02X", buf[i]);
      chksum -= buf[i];
    }
    fprintf(fout, "%02X\n", chksum);
    pa += sz;
  }
  if (entry_point)
  {
    chksum = -(ep + (ep >> 8) + (ep >> 16));
    fprintf(fout, ":00%06lX%02X\n", ep, chksum);
  }

  if (fin && ferror(fin))
  {
    fprintf(stderr, "Can't read file \"%s\".\n", nin);
    fclose(fout);
    fout = NULL;
    remove(nout);
    goto lend;
  }

  if (ferror(fout))
  {
    fprintf(stderr, "Can't write file \"%s\".\n", nout);
    fclose(fout);
    fout = NULL;
    remove(nout);
    goto lend;
  }

  err = EXIT_SUCCESS;

lend:
  if (fout)
    fclose(fout);
  if (fin)
    fclose(fin);
  return err;
}
