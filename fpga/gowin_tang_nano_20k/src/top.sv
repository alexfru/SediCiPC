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
 * Top module combining CPU, devices, memory.
 */

`include "hwconfig.vh"
`include "hwregaddrs.vh"
`include "hwregs.vh"

`ifndef UNDEFINED
`define CLK clk
`define CLK_RATE 27_000_000
`endif
`ifdef UNDEFINED
`define CLK half_clk
`define CLK_RATE 13_500_000
`endif
`ifdef UNDEFINED
`define CLK osc_clk
//`define CLK_RATE 13_888_889 // 250 MHz / 18
//`define CLK_RATE 15_625_000 // 250 MHz / 16
//`define CLK_RATE 17_857_143 // 250 MHz / 14
`define CLK_RATE 20_833_333 // 250 MHz / 12
//`define CLK_RATE 25_000_000 // 250 MHz / 10
//`define CLK_RATE 31_250_000 // 250 MHz / 8
//`define CLK_RATE 41_666_667 // 250 MHz / 6
`endif
`ifdef UNDEFINED
`define CLK pixel_clk
`define CLK_RATE 25_000_000
`endif
`ifdef UNDEFINED
`define CLK manual_clk
`endif

/*
 * Crude 5x frequency divider.
 *
 * DVI TX's serial clock must be 5x the pixel clock.
 * With this we're obtaining the pixel clock from DVI TX's serial clock.
 */
module VgaClkDiv5
(
  input        clk_in,
               rst,
  output logic clk_out
);

`ifdef UNDEFINED
  logic [2:0] cnt;

  always_ff @(posedge clk_in or posedge rst)
    if (rst) begin
      cnt <= '0;
      clk_out <= '0;
    end else begin
      if (cnt == 3'd4)
        cnt <= '0;
      else
        cnt <= cnt + 1'b1;
      if (cnt <= 3'd2)
        clk_out <= '0;
      else
        clk_out <= '1;
    end
`else
  CLKDIV clkdiv_inst
  (
    .CLKOUT(clk_out),
    .HCLKIN(clk_in),
    .RESETN(!rst),
    .CALIB('1)
  );
  defparam clkdiv_inst.DIV_MODE = "5";
  defparam clkdiv_inst.GSREN = "false";
`endif

endmodule

module top
(
  input clk,

  input [1:0] buttons,
  output [5:0] leds,

  input uart_rx,
  output uart_tx,

  output tmds_clk_p, tmds_clk_n,
  output [2:0] tmds_data_p, tmds_data_n,

  inout ps2_clk__usb_d_plus,
  inout ps2_data__usb_d_minus,

  output sd_clk,
  output sd_cmd,
  input sd_dat0,
  output sd_dat1, sd_dat2, sd_dat3
);

  // Push-button S1 is the reset.
  wire rst = buttons[0];

  // Push-button S2 may be used as the manual clock.
  wire manual_clk;
  Debouncer debouncer(.clkin(clk), .buttin(buttons[1]), .buttout(manual_clk));

  wire half_clk;
`ifdef UNDEFINED
  ClkDivider #(.WIDTH(2), .POW2DIVIDER(0)) clkdivider(.clkin(clk), .counter(), .clkout(half_clk));
`else
//  CLKDIV2 clkdiv2_inst(.CLKOUT(half_clk), .HCLKIN(clk), .RESETN(!rst)); // CLKDIV2 is broken?
  CLKDIV clkdiv_inst
  (
    .CLKOUT(half_clk),
    .HCLKIN(clk),
    .RESETN(!rst),
    .CALIB('1)
  );
  defparam clkdiv_inst.DIV_MODE = "2";
  defparam clkdiv_inst.GSREN = "false";
`endif

  wire osc_clk;
  Gowin_OSC iosc(.oscout(osc_clk));

  wire clk126MHz, pixel_clk;
  Gowin_rPLL_27to126MHz pll
  (
    .clkout(clk126MHz),
    .lock(),
    .reset(rst),
    .clkin(clk)
  );
  VgaClkDiv5 clkDiv5
  (
    .clk_in(clk126MHz),
    .rst(rst),
    .clk_out(pixel_clk)
  );

  wire mem_cs, mem_oe, mem_we, mem_wide;
  wire [21:0] mem_addr;
  wire [15:0] data_bus;
  wire [14:0] video_addr;
  wire [15:0] video_data;
  Mem
  #(
    .ADDR_WIDTH(22),
    .RAM_SIZE_IN_KB(`RAM_SIZE_IN_KB)
  ) mem
  (
    .clk(`CLK),
    .rst(rst),
    .cs(mem_cs),
    .oe(mem_oe),
    .we(mem_we),
    .wide(mem_wide),
    .addr(mem_addr),
    .iodata(data_bus),

    .pixel_clk(pixel_clk),
    .vaddr({6'b0, video_addr[14:0], 1'b0}),
    .vdata(video_data)
  );

  wire sys_reg_oe, sys_reg_we;
  wire [15:0] sys_reg_addr;
  wire button_irq, timer_irq;

  Cpu icpu
  (
    .clk(`CLK),
    .rst(rst),

    .mem_cs(mem_cs),
    .mem_oe(mem_oe),
    .mem_we(mem_we),
    .mem_wide(mem_wide),
    .mem_addr(mem_addr),
    .data_bus(data_bus),

    .sys_reg_oe(sys_reg_oe),
    .sys_reg_we(sys_reg_we),
    .sys_reg_addr(sys_reg_addr),

    .irq_i({button_irq, 4'b0, timer_irq}), // IRQs from devices

    .debug_leds(/*leds*/)
  );

  SysInfo
  #(
    .BASE_ADDR(`SYSINFO_BASE_ADDR),
    .RAM_SIZE_IN_KB(`RAM_SIZE_IN_KB)
  ) isysinfo
  (
    .clk(`CLK),
    .rst(rst),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we)
  );

  Leds
  #(
    .BASE_ADDR(`LEDS_BASE_ADDR),
    .LED_CNT(6),
    .INVERT(1)
  ) ileds
  (
    .clk(`CLK),
    .rst(rst),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we),

    .leds_out(leds)
  );

  Buttons
  #(
    .BASE_ADDR(`BUTTONS_BASE_ADDR),
    .BUTTON_CNT(1)
  ) ibtns
  (
    .clk(`CLK),
    .rst(rst),
    .button_in(buttons[1]),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we),

    .irq(button_irq)
  );

  Timer
  #(
    .BASE_ADDR(`TIMER_BASE_ADDR),
    .CLK_PREDIVIDER(27) // 27 MHz clk will be first divided to 1 MHz
  ) itimer
  (
    .clk_bus(`CLK),
    .clk_to_count(clk),
    .rst(rst),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we),

    .irq(timer_irq)
  );

`ifndef UNDEFINED
`ifdef CLK_RATE
  UartAdapter
  #(
    .CLK_RATE(`CLK_RATE),
    .BAUD_RATE(`UART_BAUD_RATE),
    .BASE_ADDR(`UART_BASE_ADDR),
    .RX_FIFO_LENGTH(`UART_RX_FIFO_LENGTH)
  ) iuart
  (
    .clk(`CLK),
    .rst(rst),

    .uart_rx(uart_rx),
    .uart_tx(uart_tx),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we)
  );
`else
  assign uart_tx = uart_rx;
`endif
`else
  assign uart_tx = uart_rx;
`endif

`ifndef UNDEFINED
  SDCardAdapter
  #(
    .BASE_ADDR(`SDCARD_BASE_ADDR)
  ) isdca
  (
    .clk(`CLK),
    .reset(rst),

    .card_cs(sd_dat3),
    .card_mosi(sd_cmd),
    .card_miso(sd_dat0),
    .card_clk(sd_clk),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we),

    .debug_state()
  );

  assign {sd_dat1, sd_dat2} = '1;
`endif

`ifndef UNDEFINED
  wire vga_h_sync, vga_v_sync, vga_visible;
  wire [7:0] vga_r, vga_g, vga_b;

`ifndef UNDEFINED
  Gowin_DVI_TX dvi_tx
  (
    .I_rst_n(!rst),
    .I_serial_clk(clk126MHz),
    .I_rgb_clk(pixel_clk),
    .I_rgb_vs(!vga_v_sync),
    .I_rgb_hs(!vga_h_sync),
    .I_rgb_de(vga_visible),
    .I_rgb_r(vga_r),
    .I_rgb_g(vga_g),
    .I_rgb_b(vga_b),
    .O_tmds_clk_p(tmds_clk_p),
    .O_tmds_clk_n(tmds_clk_n),
    .O_tmds_data_p(tmds_data_p),
    .O_tmds_data_n(tmds_data_n)
  );
`else
  hdmi hdmi_out
  (
    .hdmi_clk(pixel_clk),
    .hdmi_clk_5x(clk126MHz),
    .hve({vga_visible, !vga_v_sync, !vga_h_sync}), // Image sync signals: { display_enable, vsync, hsync }
    .rgb({vga_r, vga_g, vga_b}),
    .reset(rst),
    .hdmi_tx_n({tmds_clk_n, tmds_data_n}),
    .hdmi_tx_p({tmds_clk_p, tmds_data_p})
  );
`endif

  // 512-char 8x8 font.
  wire [11:0] font_addr;
  wire [7:0] font_data;

`ifndef UNDEFINED
  // Use block SRAM (BSRAM) with pipelined reads.
  localparam font_mem_synchronous = 1;
  Gowin_pROM_font ifnt
  (
    .dout(font_data),
    .clk(pixel_clk),
    .oce('1),
    .ce('1),
    .reset(rst),
    .ad(font_addr)
  );
`endif
`ifdef UNDEFINED
  /*
   * Use shadow SRAM (SSRAM) with non-pipelined reads.
   * N.B. this uses all 4KB of SSRAM, which increases the
   * number of logic cells used (seemingly, the number of
   * cells doubles) and also introduces instability of
   * video.
   */
  localparam font_mem_synchronous = 0;
  Gowin_RAM16SDP_font ifnt
  (
    .dout(font_data),
    .wre('0),
    .wad('0),
    .di('0),
    .rad(font_addr),
    .clk(pixel_clk)
  );
`endif
`ifdef UNDEFINED
  /*
   * Use ROM16 with non-pipelined reads.
   * N.B. ROM16 may take very long to route.
   */
  localparam font_mem_synchronous = 0;
  Gowin_ROM16_font ifnt
  (
    .dout(font_data),
    .ad(font_addr)
  );
`endif

  VgaAdapter
  #(
    .BASE_ADDR(`VGA_BASE_ADDR),
    .FONT_MEM_SYNCHRONOUS(font_mem_synchronous)
  ) iva
  (
    .clk(`CLK),
    .pixel_clk(pixel_clk),
    .rst(rst),
    .video_addr(video_addr),
    .video_data(video_data),
    .font_addr(font_addr),
    .font_data(font_data),
    .vga_h_sync(vga_h_sync),
    .vga_v_sync(vga_v_sync),
    .vga_visible(vga_visible),
    .vga_r(vga_r),
    .vga_g(vga_g),
    .vga_b(vga_b),
    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we)
  );
`endif

`ifdef UNDEFINED
  assign ps2_clk__usb_d_plus = 'z;
  assign ps2_data__usb_d_minus = 'z;
`else
  Ps2KeyboardAdapter
  #(
    .CLK_RATE(`CLK_RATE),
    .BASE_ADDR(`PS2_KBD_BASE_ADDR),
    .RX_FIFO_LENGTH(`PS2_KBD_RX_FIFO_LENGTH)
  ) ips2kbd
  (
    .clk(`CLK),
    .rst(rst),

    .ps2_clk(ps2_clk__usb_d_plus),
    .ps2_data(ps2_data__usb_d_minus),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we)
  );
`endif

endmodule
