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
 * Hardware registers addresses.
 */

#ifndef HWREGS_H_
#define HWREGS_H_

#define MEMSEL_BASE_ADDR 0x0000


#define SYSINFO_BASE_ADDR    0x0100
#define SYSINFO_REG_CPU_VER  0
#define SYSINFO_REG_HW_VER   1
#define SYSINFO_REG_RAM_SIZE 2


#define LEDS_BASE_ADDR 0x0200
#define LEDS_REG_STATE 0


#define BUTTONS_BASE_ADDR 0x0300
#define BUTTONS_REG_STATE 0
#define BUTTONS_IRQ       5


#define TIMER_BASE_ADDR 0x0400
#define TIMER_REG_COUNT 0
#define TIMER_IRQ       0


#define UART_BASE_ADDR  0x0500
#define UART_REG_DATA   0
#define UART_REG_STATUS 1


#define SDCARD_BASE_ADDR         0x0600
#define SDCARD_REG_STATUS        0
#define SDCARD_REG_CMD           1
#define SDCARD_REG_DATA          2
#define SDCARD_REG_ERROR         3
#define SDCARD_REG_CAPACITY15_0  4
#define SDCARD_REG_CAPACITY31_16 5
#define SDCARD_REG_ADDR15_0      6
#define SDCARD_REG_ADDR31_16     7


#define VGA_BASE_ADDR           0x0700
#define VGA_REG_MODE_CNT        0
#define VGA_REG_MODE            1
#define VGA_REG_V_LINES         2
#define VGA_REG_BLINKER_H_START 3
#define VGA_REG_BLINKER_V_START 4
#define VGA_REG_BLINKER_H_STOP  5
#define VGA_REG_BLINKER_V_STOP  6
#define VGA_REG_BLINKER_COLOR   7
#define VGA_REG_PALETTE0        0x10
#define VGA_REG_PALETTE1        0x11
#define VGA_REG_PALETTE2        0x12
#define VGA_REG_PALETTE3        0x13
#define VGA_REG_PALETTE4        0x14
#define VGA_REG_PALETTE5        0x15
#define VGA_REG_PALETTE6        0x16
#define VGA_REG_PALETTE7        0x17
#define VGA_REG_PALETTE8        0x18
#define VGA_REG_PALETTE9        0x19
#define VGA_REG_PALETTE10       0x1A
#define VGA_REG_PALETTE11       0x1B
#define VGA_REG_PALETTE12       0x1C
#define VGA_REG_PALETTE13       0x1D
#define VGA_REG_PALETTE14       0x1E
#define VGA_REG_PALETTE15       0x1F
#define VGA_REG_INFO_MODE       0x20
#define VGA_REG_INFO_H_DIM      0x21
#define VGA_REG_INFO_V_DIM      0x22
#define VGA_REG_INFO_PIX2PAL    0x23

#define VGA_MODE_TEXT80X30         0
#define VGA_MODE_TEXT80X60         1
#define VGA_MODE_TEXT40X30         2
#define VGA_MODE_320X240X1BPP      3
#define VGA_MODE_320X240X2BPP_WARM 4 // black, green, red, yellow
#define VGA_MODE_320X240X2BPP_COOL 5 // black, cyan, magenta, white
#define VGA_MODE_320X240X4BPP      6


#define PS2_KBD_BASE_ADDR  0x0800
#define PS2_KBD_REG_DATA   0
#define PS2_KBD_REG_STATUS 1


#define USB_KBD_BASE_ADDR 0x0900

#endif
