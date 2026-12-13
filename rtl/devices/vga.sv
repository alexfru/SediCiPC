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
 * Text and graphics in VGA 640x480 mode.
 */

/*
 * TBD:
 *
 * / VGA modes:
 *   + color text:
 *     + 40x25-30 (2-2.5KB)
 *     + 80x25-30 (4-5KB)
 *     + 80x50-60 (8-9.5KB)
 *       + possibly with 9-bit character codes (repurpose one bit of
 *         e.g. background color: there's already such a bit in the background
 *         color field of the VGA color/attribute byte: bit 7 is for flashing/blinking;
 *         N.B. EGA/VGA supports 512-char fonts, but uses bit 3 of the attribute
 *         byte to select one of the two 256-char halves of the font)
 *       = N.B. better looking chars can be 8x9, 8x10 or 8x12 in size
 *   / monochrome and color graphics:
 *     + 320x200-240x1bpp (8-10KB)
 *       accesses palette colors 0 (black) and 15 (white)
 *     + 320x200-240x2bpp (16-19KB)
 *       + mode with warm colors accesses these palette colors:
 *         + 0 (black), 10 (bright green), 12 (bright red) and 14 (bright yellow)
 *       + mode with cool colors accesses these palette colors:
 *         + 0 (black), 11 (bright cyan), 13 (bright magenta) and 15 (white)
 *     + 320x200-240x4bpp (32-38KB)
 *       access all palette colors 0 through 15
 *     ? 640x200-240x1bpp (16-19KB)
 *     ? 640x200-240x2bpp (32-38KB)
 *     ? 640x400-480x1bpp (32-38KB)
 *   + blinking cursor in H/W
 *     + text mode: invert/XOR bit/pixel from font
 *     + graphics mode: replace pixel's color with value from dedicated register
 *   + output fewer than 480 lines to constrain video buffer sizes
 *     by powers of 2, e.g. 2KB, 4KB, 8KB, 16KB, 32KB
 *     (instead of 2.5KB, 5KB, 10KB, 19KB, 38KB)
 *     ? when fewer than 480 lines are displayed (especially, if it's 400),
 *       center the picture vertically
 *   + programmable (loadable/savable) palette (can start with fixed)
 *   + r/o registers describing current mode (text/graphics, bpp,
 *     width & height)
 *   ? programmable (loadable/savable) font (can start with fixed)
 *   - add a software reset to reset mode, palette, v_lines, cursor position & color, etc
 *   ? hardware vertical scrolling (have the top row/scan line in a r/w register
 *     and wrap from maximum row/scan line to row/scan line 0)
 */

`include "vga.vh"
`include "hwregs.vh"

/*
 * Computes video memory address from on-screen position.
 *
 * It appears that `v_pos` * 320 + `h_pos` can be computed as
 * a single addition of two numbers with an intermediate carry
 * computed in a special way.
 * N.B. when `h_pos` and `v_pos` are outside the visible area,
 * the address may be outside the video buffer bounds too.
 */
module VgaPos2addr320x240
(
  input [7:0] v_pos, // [0, 239]
        [8:0] h_pos, // [0, 319]
  output [16:0] addr // [0, 240 * 320 - 1]: v_pos * 320 + h_pos
);
`ifdef UNDEFINED
  assign addr = 17'(v_pos * 'd320 + h_pos);
`else
  wire [1:0] mid2;
  wire carry;
  assign {carry, mid2} = h_pos[7:6] + v_pos[1:0];
  wire carry_in = carry | h_pos[8];
  wire [9:0] hi9 = {v_pos, carry_in} + {v_pos[7:2], carry_in};
  assign addr = {hi9[9:1], mid2, h_pos[5:0]};
`endif
endmodule

module VgaPos2addr80x60
(
  input [5:0] v_pos, // [0, 59]
        [6:0] h_pos, // [0, 79]
  output [12:0] addr // [0, 60 * 80 - 1]: v_pos * 80 + h_pos
);
`ifdef UNDEFINED
  assign addr = 13'(v_pos * 'd80 + h_pos);
`else
  wire [1:0] mid2;
  wire carry;
  assign {carry, mid2} = h_pos[5:4] + v_pos[1:0];
  wire carry_in = carry | h_pos[6];
  wire [7:0] hi7 = {v_pos, carry_in} + {v_pos[5:2], carry_in};
  assign addr = {hi7[7:1], mid2, h_pos[3:0]};
`endif
endmodule

module VgaPos2addr40x30
(
  input [4:0] v_pos, // [0, 29]
        [5:0] h_pos, // [0, 39]
  output [10:0] addr // [0, 30 * 40 - 1]: v_pos * 40 + h_pos
);
`ifdef UNDEFINED
  assign addr = 11'(v_pos * 'd40 + h_pos);
`else
  wire [1:0] mid2;
  wire carry;
  assign {carry, mid2} = h_pos[4:3] + v_pos[1:0];
  wire carry_in = carry | h_pos[5];
  wire [6:0] hi6 = {v_pos, carry_in} + {v_pos[4:2], carry_in};
  assign addr = {hi6[6:1], mid2, h_pos[2:0]};
`endif
endmodule

/*
 * Generates horizontal and vertical sync signals and
 * horizontal and vertical ray coordinates sweeping across the screen.
 *
 * When `start_mem_read` transitions from low to high, a pipelined read
 * from synchronous video memory must start for the first pixel of the
 * current scanline. One clock cycle later, that pixel will be displayed
 * and the next pixel's pipelined read will commence, and so on.
 *
 * Assuming pixels are stored in video memory left to right, top to bottom
 * and without any gaps, the pixel address is `v_pos` * `H_PIXELS` + `h_pos`.
 *
 * `visible` is `start_mem_read` delayed by exactly one clock cycle.
 * It merely tells when visible output is generated.
 *
 * `v_lines` together with `line_visible` can be used to limit the number
 * of scanlines to less than `V_PIXELS` (480) if needed (may be useful to
 * constrain the video buffer size by a power of 2 by using 200 or 400
 * scanlines instead of 240 or 480).
 *
 * `blinker_h_start`, `blinker_v_start`, `blinker_h_start` and
 * `blinker_v_start` specify the blinking rectangle cursor location
 * in the 640x480 space. `blinker` is the state of the blinking cursor,
 * off or on.
 */
module VgaRasterScanner
#(
  parameter H_PIXELS          = 640,
            H_FRONT_PORCH_LEN =  16,
            H_SYNC_LEN        =  96,
            H_BACK_PORCH_LEN  =  48,
            V_PIXELS          = 480,
            V_FRONT_PORCH_LEN =  10,
            V_SYNC_LEN        =   2,
            V_BACK_PORCH_LEN  =  33
)
(
  input      pixel_clk,
             rst,
             [$clog2(H_PIXELS - 1)-1:0] blinker_h_start,
             [$clog2(V_PIXELS - 1)-1:0] blinker_v_start,
             [$clog2(H_PIXELS - 1)-1:0] blinker_h_stop,
             [$clog2(V_PIXELS - 1)-1:0] blinker_v_stop,
             [$clog2(V_PIXELS)-1:0] v_lines,

  output logic [$clog2(H_PIXELS + H_FRONT_PORCH_LEN +
                     H_SYNC_LEN + H_BACK_PORCH_LEN - 1)-1:0] h_pos,
         logic [$clog2(V_PIXELS + V_FRONT_PORCH_LEN +
                     V_SYNC_LEN + V_BACK_PORCH_LEN - 1)-1:0] v_pos,
         logic h_sync,
         logic v_sync,
         logic start_mem_read,
         logic visible,
         blinker,
         line_visible
);

  localparam H_SYNC_START = H_PIXELS + H_FRONT_PORCH_LEN,
             H_SYNC_END = H_SYNC_START + H_SYNC_LEN,
             H_TOTAL = H_SYNC_END + H_BACK_PORCH_LEN,
             V_SYNC_START = V_PIXELS + V_FRONT_PORCH_LEN,
             V_SYNC_END = V_SYNC_START + V_SYNC_LEN,
             V_TOTAL = V_SYNC_END + V_BACK_PORCH_LEN,
             VISIBLE_AREA = H_PIXELS * V_PIXELS;

  logic [$clog2(H_TOTAL - 1)-1:0] next_h_pos;
  logic [$clog2(V_TOTAL - 1)-1:0] next_v_pos;
  logic [5:0] frame_cnt;
  logic [5:0] next_frame_cnt;

  always_comb begin
    if (h_pos < H_TOTAL - 1) begin
      next_h_pos = h_pos + 1'b1;
      next_v_pos = v_pos;
      next_frame_cnt = frame_cnt;
    end else begin
      next_h_pos = '0;
      if (v_pos < V_TOTAL - 1) begin
        next_v_pos = v_pos + 1'b1;
        next_frame_cnt = frame_cnt;
      end else begin
        next_v_pos = '0;
        next_frame_cnt = frame_cnt + 1'b1;
      end
    end
  end

  logic delayed_start_mem_read;
  logic v_sync_1;

  always_ff @(posedge pixel_clk or posedge rst)
    if (rst) begin
      h_pos <= H_TOTAL - 1;
      v_pos <= V_TOTAL - 1;
      h_sync <= '1;
      v_sync_1 <= '1;
      v_sync <= '1;
      start_mem_read <= '0;
      delayed_start_mem_read <= '0;
      visible <= '0;
      frame_cnt <= '0;
    end else begin
      h_pos <= next_h_pos;
      v_pos <= next_v_pos;
      h_sync <= (h_pos < H_SYNC_START + 1 || h_pos >= H_SYNC_END + 1);
      v_sync_1 <= (v_pos < V_SYNC_START || v_pos >= V_SYNC_END);
      v_sync <= v_sync_1;
      start_mem_read <= (next_h_pos < H_PIXELS && next_v_pos < V_PIXELS);
      delayed_start_mem_read <= start_mem_read;
      visible <= delayed_start_mem_read;
      frame_cnt <= next_frame_cnt;
    end

  assign blinker = frame_cnt[5] &
    (h_pos >= blinker_h_start && h_pos <= blinker_h_stop) &
    (v_pos >= blinker_v_start && v_pos <= blinker_v_stop);

  assign line_visible = v_pos < v_lines;

endmodule

module Vga
#(
  parameter FONT_MEM_SYNCHRONOUS
)
(
  input pixel_clk, // 25-26 MHz
  input reset,

  input [2:0] mode, // VgaMode's VGA_MODE_SMTH_SMTH constant
  input [9:0] blinker_h_start, // [0, 639]
  input [8:0] blinker_v_start, // [0, 479]
  input [9:0] blinker_h_stop,  // [0, 639]; use blinker_h_stop < blinker_h_start to
  input [8:0] blinker_v_stop,  // [0, 479]; hide the blinking cursor
  input [3:0] blinker_color, // [0,15]: color for graphics modes
  input [8:0] v_lines, // 480 (or less (e.g. 400) for 200- and 400-line modes)

  output logic [14:0] video_addr, // address of 16-bit word (byte address is twice this)
  input [15:0] video_data, // data from above address (clock: pixel_clk;
                           // expecting synchronous video memory)

  output [11:0] font_addr, // address of byte from 512-char 8x8 font
  input [7:0] font_data, // font data from above address (clock: pixel_clk)

  input [14:0] palette[16], // {RRRRR,GGGGG,BBBBB}

  output vga_h_sync,
  output vga_v_sync,
  output vga_visible,
  output [7:0] vga_r,
  output [7:0] vga_g,
  output [7:0] vga_b
);

  // Generate basic signals and position/coordinates for VGA 640x480 mode.
  wire [9:0] vga_h_pos;
  wire [9:0] vga_v_pos;
  wire vga_h_sync0, vga_v_sync0, vga_visible0/*, vga_start_mem_read*/;
  wire blinker0, del4_blinker, line_visible0, del2_line_visible, del4_line_visible;
  Delay2 ib0(.clk(pixel_clk), .in(blinker0), .out(del2_blinker));
  Delay2 ib1(.clk(pixel_clk), .in(del2_blinker), .out(del4_blinker));
  Delay2 ilv2(.clk(pixel_clk), .in(line_visible0), .out(del2_line_visible));
  Delay4 ilv4(.clk(pixel_clk), .in(line_visible0), .out(del4_line_visible));
  VgaRasterScanner vrs
  (
    .pixel_clk(pixel_clk),
    .rst(reset),
    .blinker_h_start(blinker_h_start),
    .blinker_v_start(blinker_v_start),
    .blinker_h_stop(blinker_h_stop),
    .blinker_v_stop(blinker_v_stop),
    .v_lines(v_lines),
    .h_pos(vga_h_pos),
    .v_pos(vga_v_pos),
    .h_sync(vga_h_sync0),
    .v_sync(vga_v_sync0),
    .start_mem_read(/*vga_start_mem_read*/),
    .visible(vga_visible0),
    .blinker(blinker0),
    .line_visible(line_visible0)
  );

  /*
   * N.B. We'll be scaling 320x240 and 640x240 video buffers
   * to 640x480 actual screen resolution.
   *
   * Also, the 8x8 font will be stretched to 16 pixels of height
   * (and width) in the relevant text mode(s).
   */

  // Graphics mode address computation.
  wire [16:0] pixel_no;
  VgaPos2addr320x240 pos2addr(vga_v_pos[8:1], vga_h_pos[9:1], pixel_no);
  wire [3:0] delayed_pixel_no2;
  Delay2#(.WIDTH(4)) idp2(
    .clk(pixel_clk), .in(pixel_no[3:0]), .out(delayed_pixel_no2));

  // Text mode address computation.
  wire [12:0] text_addr80;
  VgaPos2addr80x60 tpos2addr80(
    ((mode == VGA_MODE_TEXT80X60) ? vga_v_pos[8:3] : {1'b0, vga_v_pos[8:4]}),
    vga_h_pos[9:3],
    text_addr80);
  wire [10:0] text_addr40;
  VgaPos2addr40x30 tpos2addr40(vga_v_pos[8:4], vga_h_pos[9:4], text_addr40);

  // Determine video memory address.
  wire mode_is_text = mode < VGA_MODE_320X240X1BPP;
  always_comb begin
    video_addr = '0;
    case (mode)
      VGA_MODE_TEXT80X30: video_addr = {2'b0, text_addr80};
      VGA_MODE_TEXT80X60: video_addr = {2'b0, text_addr80};
      VGA_MODE_TEXT40X30: video_addr = {4'b0, text_addr40};
      VGA_MODE_320X240X1BPP: video_addr = {2'b0, pixel_no[16:4]};
      VGA_MODE_320X240X2BPP_WARM,
      VGA_MODE_320X240X2BPP_COOL: video_addr = {1'b0, pixel_no[16:3]};
      VGA_MODE_320X240X4BPP: video_addr = pixel_no[16:2];
    endcase
  end

  // Swap bytes in video/pixel data for graphics mode.
  wire [15:0] pixel_data = {video_data[7:0], video_data[15:8]};

  // Extract pixel for 320x240x1bpp mode.
  wire [3:0] pixel_1bpp = {4{pixel_data[~delayed_pixel_no2[3:0]]}};

  // Extract pixel for 320x240x2bpp mode.
  wire [7:0] pixel_data_2bpp_1 = {
    pixel_data[0*2+1], pixel_data[1*2+1], pixel_data[2*2+1], pixel_data[3*2+1],
    pixel_data[4*2+1], pixel_data[5*2+1], pixel_data[6*2+1], pixel_data[7*2+1]
  };
  wire [7:0] pixel_data_2bpp_0 = {
    pixel_data[0*2+0], pixel_data[1*2+0], pixel_data[2*2+0], pixel_data[3*2+0],
    pixel_data[4*2+0], pixel_data[5*2+0], pixel_data[6*2+0], pixel_data[7*2+0]
  };
  wire pixel_2bpp_r = pixel_data_2bpp_1[delayed_pixel_no2[2:0]];
  wire pixel_2bpp_g = pixel_data_2bpp_0[delayed_pixel_no2[2:0]];
  wire [3:0] pixel_2bpp_warm = { // black, green, red, yellow
    pixel_2bpp_r | pixel_2bpp_g, // intensity
    pixel_2bpp_r, // red
    pixel_2bpp_g, // green
    1'b0 // blue
  };
  wire [3:0] pixel_2bpp_cold = { // black, cyan, magenta, white
    pixel_2bpp_r | pixel_2bpp_g, // intensity
    pixel_2bpp_r, // red
    pixel_2bpp_g, // green
    pixel_2bpp_r | pixel_2bpp_g // blue
  };

  // Extract pixel for 320x240x4bpp mode.
  wire [3:0] pixel_data_4bpp_3 = {
    pixel_data[0*4+3], pixel_data[1*4+3], pixel_data[2*4+3], pixel_data[3*4+3]
  };
  wire [3:0] pixel_data_4bpp_2 = {
    pixel_data[0*4+2], pixel_data[1*4+2], pixel_data[2*4+2], pixel_data[3*4+2]
  };
  wire [3:0] pixel_data_4bpp_1 = {
    pixel_data[0*4+1], pixel_data[1*4+1], pixel_data[2*4+1], pixel_data[3*4+1]
  };
  wire [3:0] pixel_data_4bpp_0 = {
    pixel_data[0*4+0], pixel_data[1*4+0], pixel_data[2*4+0], pixel_data[3*4+0]
  };
  wire [3:0] pixel_4bpp = {pixel_data_4bpp_3[delayed_pixel_no2[1:0]],
                           pixel_data_4bpp_2[delayed_pixel_no2[1:0]],
                           pixel_data_4bpp_1[delayed_pixel_no2[1:0]],
                           pixel_data_4bpp_0[delayed_pixel_no2[1:0]]};

  // 4-bit (Intensity,R,G,B) pixel for graphics mode.
  logic [3:0] gfx_pixel_tmp;
  wire [3:0] gfx_pixel = del2_blinker ? blinker_color : gfx_pixel_tmp;
  always_comb begin
    gfx_pixel_tmp = '0;
    case (mode)
      VGA_MODE_320X240X1BPP: gfx_pixel_tmp = pixel_1bpp;
      VGA_MODE_320X240X2BPP_WARM: gfx_pixel_tmp = pixel_2bpp_warm;
      VGA_MODE_320X240X2BPP_COOL: gfx_pixel_tmp = pixel_2bpp_cold;
      VGA_MODE_320X240X4BPP: gfx_pixel_tmp = pixel_4bpp;
    endcase
  end

  // 512-char 8x8 font.
  wire [7:0] font_data_tmp;
  if (FONT_MEM_SYNCHRONOUS) begin
    assign font_data_tmp = font_data;
  end else begin
    // Adapt to the expected pipelined read behavior through a delay.
    Delay2 #(.WIDTH(8)) idf(.clk(pixel_clk), .in(font_data), .out(font_data_tmp));
  end

  /*
   * Delay horizontal and vertical text positions.
   * We'll need the vertical position to read the needed byte from the font.
   * We'll need the horizontal position to extract the needed bit/pixel from
   * that font byte.
   */
  wire [2:0] del2_vga_v_pos, del4_vga_h_pos;
  Delay2#(.WIDTH(3)) idvpos2(
    .clk(pixel_clk),
    .in((mode == VGA_MODE_TEXT80X60) ? vga_v_pos[2:0] : vga_v_pos[3:1]),
    .out(del2_vga_v_pos));
  Delay4#(.WIDTH(3)) idhpos4(
    .clk(pixel_clk),
    .in((mode == VGA_MODE_TEXT40X30) ? vga_h_pos[3:1] : vga_h_pos[2:0]),
    .out(del4_vga_h_pos));

  /*
   * Compute the address within the font using the video data
   * (character + attribute bytes) and the delayed vertical position.
   */
  assign font_addr = {video_data[15], video_data[7:0], del2_vga_v_pos};

  /*
   * Extract the bit/pixel from the read font byte
   * using the delayed horizontal position.
   */
  wire font_pixel = font_data_tmp[~del4_vga_h_pos] ^ del4_blinker;

  /*
   * Delay the attribute byte to later apply its colors to the bit/pixel
   * from the font when said bit/pixel is available.
   */
  wire [6:0] del2_text_attr;
  Delay2#(.WIDTH(7)) idattr2(
    .clk(pixel_clk), .in(video_data[14:8]), .out(del2_text_attr));

  // 4-bit (Intensity,R,G,B) pixel for text mode.
  wire [3:0] text_pixel =
    font_pixel ? del2_text_attr[3:0] : {1'b0, del2_text_attr[6:4]};

  // Final 4-bit (Intensity,R,G,B) pixel.
  wire [3:0] pixel = mode_is_text ? text_pixel : gfx_pixel;

  // Whether the pixel is visible.
  wire pv = mode_is_text ? del4_line_visible : del2_line_visible;

  /*
   * Use the 4-bit (Intensity,R,G,B) pixel as an index into the palette to
   * get the final R, G and B for the VGA display.
   */
`ifdef UNDEFINED
  // Synthesized palette.
  wire [7:0] dark_gray = 8'h55 & {8{pixel[3:0] == 'd8}}; // 55 for color 8 only
  wire [7:0] t = 8'hAA | {8{pixel[3]}};
  wire [7:0] r = ({8{pixel[2]}} & t) | dark_gray; // 00, 55, AA or FF
  wire [7:0] g = ({8{pixel[1]}} & t) | dark_gray; // ditto
  wire [7:0] b = ({8{pixel[0]}} & t) | dark_gray; // ditto
`endif
`ifdef UNDEFINED
  // CGA palette (with yellow instead of brown).
  wire [7:0] pal_r[16] = '{
    'h00, 'h00, 'h00, 'h00, 'hAA, 'hAA, 'hAA, 'hAA,
    'h55, 'h55, 'h55, 'h55, 'hFF, 'hFF, 'hFF, 'hFF
  };
  wire [7:0] pal_g[16] = '{
    'h00, 'h00, 'hAA, 'hAA, 'h00, 'h00, /*'h55*/'hAA, 'hAA,
    'h55, 'h55, 'hFF, 'hFF, 'h55, 'h55, 'hFF, 'hFF
  };
  wire [7:0] pal_b[16] = '{
    'h00, 'hAA, 'h00, 'hAA, 'h00, 'hAA, 'h00, 'hAA,
    'h55, 'hFF, 'h55, 'hFF, 'h55, 'hFF, 'h55, 'hFF
  };
  wire [7:0] r = pal_r[pixel];
  wire [7:0] g = pal_g[pixel];
  wire [7:0] b = pal_b[pixel];
`endif
`ifndef UNDEFINED
  // Externally defined palette, e.g. in registers.
  wire [7:0] r = {palette[pixel][14:10], 3'b0};
  wire [7:0] g = {palette[pixel][9:5], 3'b0};
  wire [7:0] b = {palette[pixel][4:0], 3'b0};
`endif

  // Delayed syncs and visible for text mode.
  wire del2_vga_v_sync, del2_vga_h_sync, del2_vga_visible;
  Delay2 idv_sync2(.clk(pixel_clk), .in(vga_v_sync0), .out(del2_vga_v_sync));
  Delay2 idh_sync2(.clk(pixel_clk), .in(vga_h_sync0), .out(del2_vga_h_sync));
  Delay2 idvisible2(.clk(pixel_clk), .in(vga_visible0), .out(del2_vga_visible));

  /*
   * Select outputs from text mode network or graphics mode network.
   * And make them "registered".
   */
  Delay1 idvs(.clk(pixel_clk),
              .in(mode_is_text ? del2_vga_v_sync : vga_v_sync0),
              .out(vga_v_sync));
  Delay1 idhs(.clk(pixel_clk),
              .in(mode_is_text ? del2_vga_h_sync : vga_h_sync0),
              .out(vga_h_sync));
  Delay1 idvis(.clk(pixel_clk),
               .in(mode_is_text ? del2_vga_visible : vga_visible0),
               .out(vga_visible));
  Delay1 #(.WIDTH(8)) idr(.clk(pixel_clk), .in(r & {8{pv}}), .out(vga_r));
  Delay1 #(.WIDTH(8)) idg(.clk(pixel_clk), .in(g & {8{pv}}), .out(vga_g));
  Delay1 #(.WIDTH(8)) idb(.clk(pixel_clk), .in(b & {8{pv}}), .out(vga_b));
endmodule

module VgaAdapter
#(
  parameter BASE_ADDR,
            FONT_MEM_SYNCHRONOUS
)
(
  input clk,
  input pixel_clk, // 25-26 MHz
  input rst,

  output logic [14:0] video_addr, // address of 16-bit word (byte address is twice this)
  input [15:0] video_data, // data from above address (clock: pixel_clk;
                           // expecting synchronous video memory)

  output [11:0] font_addr, // address of byte from 512-char 8x8 font
  input [7:0] font_data, // font data from above address (clock: pixel_clk)

  output vga_h_sync,
  output vga_v_sync,
  output vga_visible,
  output [7:0] vga_r,
  output [7:0] vga_g,
  output [7:0] vga_b,

  /*
   * addr=BASE_ADDR+0: r/o, mode_cnt reg
   * addr=BASE_ADDR+1: r/w, VgaMode reg
   * addr=BASE_ADDR+2: r/w, v_lines reg
   * addr=BASE_ADDR+3: r/w, blinker_h_start reg
   * addr=BASE_ADDR+4: r/w, blinker_v_start reg
   * addr=BASE_ADDR+5: r/w, blinker_h_stop reg
   * addr=BASE_ADDR+6: r/w, blinker_v_stop reg
   * addr=BASE_ADDR+7: r/w, blinker_color reg
   * addr=BASE_ADDR+16 ...
   * addr=BASE_ADDR+31: r/w, 16 palette regs {RRRRR,GGGGG,BBBBB)
   * addr=BASE_ADDR+32 r/o, bit 15=text=!gfx, bit4...bit0=bits per pixel
   * addr=BASE_ADDR+33 r/o, horizontal dimention in pixels or characters
   * addr=BASE_ADDR+34 r/o, vertical dimention in pixels or characters
   * addr=BASE_ADDR+35 r/o, pixel to 16-color palette mapping for 1bpp &
   *                   2bpp modes:
   *                   {pal idx for pixel=3, ditto =2, ditto =1, ditto =0}
   */
  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we
);

  logic [2:0] mode;
  logic [8:0] v_lines;
  logic [9:0] blinker_h_start;
  logic [8:0] blinker_v_start;
  logic [9:0] blinker_h_stop;
  logic [8:0] blinker_v_stop;
  logic [3:0] blinker_color;
  logic [14:0] palette[16];

  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  always_ff @(posedge clk or posedge rst)
    if (rst) begin
      mode <= VGA_MODE_TEXT80X30;
      v_lines <= 'd480;
      blinker_h_start <= 'd0;
      blinker_v_start <= 'd14;
      blinker_h_stop <= 'd7;
      blinker_v_stop <= 'd15;
      blinker_color <= 'd15;
      // {RRRRR,GGGGG,BBBBB}
      palette[0] <= 'h0000; // Black
      palette[1] <= 'h0015; // Blue
      palette[2] <= 'h02A0; // Green
      palette[3] <= 'h02B5; // Cyan
      palette[4] <= 'h5400; // Red
      palette[5] <= 'h5415; // Magenta
      palette[6] <= 'h56A0; // Yellow
      palette[7] <= 'h56B5; // Bright Gray
      palette[8] <= 'h2D6B; // Dark Gray
      palette[9] <= 'h001F; // Bright Blue
      palette[10] <= 'h03E0; // Bright Green
      palette[11] <= 'h03FF; // Bright Cyan
      palette[12] <= 'h7C00; // Bright Red
      palette[13] <= 'h7C1F; // Bright Magenta
      palette[14] <= 'h7FE0; // Bright Yellow
      palette[15] <= 'h7FFF; // White
    end else if (cs & we) begin
      case (addr[7:0])
        `VGA_REG_MODE: mode <= iodata[2:0];
        `VGA_REG_V_LINES: v_lines <= iodata[8:0];
        `VGA_REG_BLINKER_H_START: blinker_h_start <= iodata[9:0];
        `VGA_REG_BLINKER_V_START: blinker_v_start <= iodata[8:0];
        `VGA_REG_BLINKER_H_STOP: blinker_h_stop <= iodata[9:0];
        `VGA_REG_BLINKER_V_STOP: blinker_v_stop <= iodata[8:0];
        `VGA_REG_BLINKER_COLOR: blinker_color <= iodata[3:0];
        `VGA_REG_PALETTE0,
        `VGA_REG_PALETTE1,
        `VGA_REG_PALETTE2,
        `VGA_REG_PALETTE3,
        `VGA_REG_PALETTE4,
        `VGA_REG_PALETTE5,
        `VGA_REG_PALETTE6,
        `VGA_REG_PALETTE7,
        `VGA_REG_PALETTE8,
        `VGA_REG_PALETTE9,
        `VGA_REG_PALETTE10,
        `VGA_REG_PALETTE11,
        `VGA_REG_PALETTE12,
        `VGA_REG_PALETTE13,
        `VGA_REG_PALETTE14,
        `VGA_REG_PALETTE15: palette[addr[3:0]] <= iodata[14:0];
      endcase
    end

  wire [15:0] info_mode[VGA_MODE_COUNT] = '{
    /*VGA_MODE_TEXT80X30        */'h8000,
    /*VGA_MODE_TEXT80X60        */'h8000,
    /*VGA_MODE_TEXT40X30        */'h8000,
    /*VGA_MODE_320X240X1BPP     */'h0001,
    /*VGA_MODE_320X240X2BPP_WARM*/'h0002,
    /*VGA_MODE_320X240X2BPP_COOL*/'h0002,
    /*VGA_MODE_320X240X4BPP     */'h0004
  };
  wire [15:0] info_h_dim[VGA_MODE_COUNT] = '{
    /*VGA_MODE_TEXT80X30        */'d80,
    /*VGA_MODE_TEXT80X60        */'d80,
    /*VGA_MODE_TEXT40X30        */'d40,
    /*VGA_MODE_320X240X1BPP     */'d320,
    /*VGA_MODE_320X240X2BPP_WARM*/'d320,
    /*VGA_MODE_320X240X2BPP_COOL*/'d320,
    /*VGA_MODE_320X240X4BPP     */'d320
  };
  wire [15:0] info_v_dim[VGA_MODE_COUNT] = '{
    /*VGA_MODE_TEXT80X30        */'d30,
    /*VGA_MODE_TEXT80X60        */'d60,
    /*VGA_MODE_TEXT40X30        */'d30,
    /*VGA_MODE_320X240X1BPP     */'d240,
    /*VGA_MODE_320X240X2BPP_WARM*/'d240,
    /*VGA_MODE_320X240X2BPP_COOL*/'d240,
    /*VGA_MODE_320X240X4BPP     */'d240
  };
  wire [15:0] info_pix2pal[VGA_MODE_COUNT] = '{
    /*VGA_MODE_TEXT80X30        */'h0,
    /*VGA_MODE_TEXT80X60        */'h0,
    /*VGA_MODE_TEXT40X30        */'h0,
    /*VGA_MODE_320X240X1BPP     */'h00F0,
    /*VGA_MODE_320X240X2BPP_WARM*/'hECA0,
    /*VGA_MODE_320X240X2BPP_COOL*/'hFDB0,
    /*VGA_MODE_320X240X4BPP     */'h0
  };

  logic [15:0] val;
  always_comb begin
    val = '0;
    case (addr[7:0])
      `VGA_REG_MODE_CNT: val = VGA_MODE_COUNT;
      `VGA_REG_MODE: val = {13'b0, mode};
      `VGA_REG_V_LINES: val = {7'b0, v_lines};
      `VGA_REG_BLINKER_H_START: val = {6'b0, blinker_h_start};
      `VGA_REG_BLINKER_V_START: val = {7'b0, blinker_v_start};
      `VGA_REG_BLINKER_H_STOP: val = {6'b0, blinker_h_stop};
      `VGA_REG_BLINKER_V_STOP: val = {7'b0, blinker_v_stop};
      `VGA_REG_BLINKER_COLOR: val = {12'b0, blinker_color};
      `VGA_REG_PALETTE0,
      `VGA_REG_PALETTE1,
      `VGA_REG_PALETTE2,
      `VGA_REG_PALETTE3,
      `VGA_REG_PALETTE4,
      `VGA_REG_PALETTE5,
      `VGA_REG_PALETTE6,
      `VGA_REG_PALETTE7,
      `VGA_REG_PALETTE8,
      `VGA_REG_PALETTE9,
      `VGA_REG_PALETTE10,
      `VGA_REG_PALETTE11,
      `VGA_REG_PALETTE12,
      `VGA_REG_PALETTE13,
      `VGA_REG_PALETTE14,
      `VGA_REG_PALETTE15: val = {1'b0, palette[addr[3:0]]};
      `VGA_REG_INFO_MODE: val = info_mode[mode];
      `VGA_REG_INFO_H_DIM: val = info_h_dim[mode];
      `VGA_REG_INFO_V_DIM: val = info_v_dim[mode];
      `VGA_REG_INFO_PIX2PAL: val = info_pix2pal[mode];
    endcase
  end

  assign iodata = (cs & oe) ? val : {16{1'bz}};

  Vga
  #(
    .FONT_MEM_SYNCHRONOUS(FONT_MEM_SYNCHRONOUS)
  ) ivga
  (
    .pixel_clk(pixel_clk),
    .reset(rst),
    .mode(mode),
    .blinker_h_start(blinker_h_start),
    .blinker_v_start(blinker_v_start),
    .blinker_h_stop(blinker_h_stop),
    .blinker_v_stop(blinker_v_stop),
    .blinker_color(blinker_color),
    .v_lines(v_lines),
    .video_addr(video_addr),
    .video_data(video_data),
    .font_addr(font_addr),
    .font_data(font_data),
    .palette(palette),
    .vga_h_sync(vga_h_sync),
    .vga_v_sync(vga_v_sync),
    .vga_visible(vga_visible),
    .vga_r(vga_r),
    .vga_g(vga_g),
    .vga_b(vga_b)
  );

endmodule
