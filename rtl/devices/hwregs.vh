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

`ifndef HW_REGS_VH_
`define HW_REGS_VH_


`define SYSINFO_REG_CPU_VER  'd0
`define SYSINFO_REG_HW_VER   'd1
`define SYSINFO_REG_RAM_SIZE 'd2


`define LEDS_REG_STATE 'd0


`define BUTTONS_REG_STATE 'd0
`define BUTTONS_IRQ       'd5


`define TIMER_REG_COUNT 'd0
`define TIMER_IRQ       'd0


`define UART_REG_DATA   'd0
`define UART_REG_STATUS 'd1


`define SDCARD_REG_STATUS        'd0
`define SDCARD_REG_CMD           'd1
`define SDCARD_REG_DATA          'd2
`define SDCARD_REG_ERROR         'd3
`define SDCARD_REG_CAPACITY15_0  'd4
`define SDCARD_REG_CAPACITY31_16 'd5
`define SDCARD_REG_ADDR15_0      'd6
`define SDCARD_REG_ADDR31_16     'd7


`define VGA_REG_MODE_CNT        'd0
`define VGA_REG_MODE            'd1
`define VGA_REG_V_LINES         'd2
`define VGA_REG_BLINKER_H_START 'd3
`define VGA_REG_BLINKER_V_START 'd4
`define VGA_REG_BLINKER_H_STOP  'd5
`define VGA_REG_BLINKER_V_STOP  'd6
`define VGA_REG_BLINKER_COLOR   'd7
`define VGA_REG_PALETTE0        'h10
`define VGA_REG_PALETTE1        'h11
`define VGA_REG_PALETTE2        'h12
`define VGA_REG_PALETTE3        'h13
`define VGA_REG_PALETTE4        'h14
`define VGA_REG_PALETTE5        'h15
`define VGA_REG_PALETTE6        'h16
`define VGA_REG_PALETTE7        'h17
`define VGA_REG_PALETTE8        'h18
`define VGA_REG_PALETTE9        'h19
`define VGA_REG_PALETTE10       'h1A
`define VGA_REG_PALETTE11       'h1B
`define VGA_REG_PALETTE12       'h1C
`define VGA_REG_PALETTE13       'h1D
`define VGA_REG_PALETTE14       'h1E
`define VGA_REG_PALETTE15       'h1F
`define VGA_REG_INFO_MODE       'h20
`define VGA_REG_INFO_H_DIM      'h21
`define VGA_REG_INFO_V_DIM      'h22
`define VGA_REG_INFO_PIX2PAL    'h23


`define PS2_KBD_REG_DATA   'd0
`define PS2_KBD_REG_STATUS 'd1

`endif
