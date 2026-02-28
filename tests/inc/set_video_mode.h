/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE set_video_mode

// ins:
//   r0 = mode
//   r1 = text mode: character and attribute to fill the screen with
//        graphics mode: color to fill the screen with
//   r2 = address (in logical data space) where video buffer is mapped
//        (graphics mode only)
//   r3 = address (in logical data space) where graphics-mode-specific
//        "constants" are to be stored by this subroutine and subsequently
//        used by subroutines drawing graphics primitives (pixels, lines,
//        boxes); the area size is 16 bytes long and its address must be
//        16-bit word-aligned (graphics mode only)
// outs:
//   r0 = 0 on success, non-zero on error
label(set_video_mode)
  addi(sp, sp, -10),
  sw(r5, sp, 8),
  sw(r4, sp, 6),
  sw(r3, sp, 4), // parameter storage area for gfx modes
  sw(r2, sp, 2), // video buffer address for gfx modes
  sw(r1, sp, 0), // char & attr or pixel color to fill screen with

  li16(r4, VGA_BASE_ADDR + VGA_REG_MODE_CNT),
  mrs(r5, r4),
  cmp(r0, r5),
  jgeu8_label(set_video_mode_err) // mode number too big

  addi(r4, r4, VGA_REG_MODE - VGA_REG_MODE_CNT),
  msr(r4, r0), // set new mode

  addi(r4, r4, VGA_REG_V_LINES - VGA_REG_MODE),
  li16(r5, 480),
  msr(r4, r5), // set 480 visible lines

  larpc15_label(r5, set_video_mode_default_palette)
  li16(r4, VGA_BASE_ADDR + VGA_REG_PALETTE15),
label(set_video_mode_palette_loop)
  lwp(r3, r5),
  msr(r4, r3),
  addi(r5, r5, 2),
  addi(r4, r4, -1),
  or(r3, r3), // last is black, all zeros
  jnz_label(set_video_mode_palette_loop) // set default palette

  li16(r4, VGA_BASE_ADDR + VGA_REG_INFO_MODE),
  mrs(r5, r4), // get new mode info
  or(r5, r5),
  jns_label(set_video_mode_gfx)

  // setting text mode...

  mov(r0, r1), // char & attr to fill/clear with
  jal15_label(text_clear_screen)

  li(r0, 1), // cursor shape: underbar
  jal15_label(text_set_cursor_shape)

  li(r0, 0), // left
  li(r1, 0), // top
  jal15_label(text_set_cursor_pos)

  j_label(set_video_mode_success)

label(set_video_mode_gfx)
  // setting graphics mode...

  addi(r4, r4, VGA_REG_BLINKER_V_START - VGA_REG_INFO_MODE),
  li(r5, 7),
  msr(r4, r5),
  addi(r4, r4, VGA_REG_BLINKER_V_STOP - VGA_REG_BLINKER_V_START),
  li(r5, 0),
  msr(r4, r5), // cursor shape: hidden (start > stop)

  lw(r3, sp, 4), // parameter storage area for gfx modes
  larpc15_label(r5, video_mode_params_dt_ptr)
  swp(r3, r5), // save video buffer address

  sw(r2, r3, 0), // store video buffer address in param area
  addi(r3, r3, 2),

  addi(r4, r0, -VGA_MODE_320X240X1BPP),
  add(r4, r4),
  larpc15_label(r0, video_mode_params_ptrs)
  add(r4, r0),
  lwp(r4, r4),
  addi16(r0, -video_mode_params_ptrs * 2),
  add(r4, r0), // r4 = video_mode_params_ptrs[new_graphics_mode]
  li(r5, 7),
label(set_video_mode_copy_params_loop)
  lwp(r0, r4),
  sw(r0, r3, 0),
  addi(r4, r4, 2),
  addi(r3, r3, 2),
  addi(r5, r5, -1),
  jnz_label(set_video_mode_copy_params_loop)

  mov(r4, r1), // color
  li(r0, 0), // x
  li(r1, 0), // y
  lw(r2, r3, -16 + 2), // width
  lw(r3, r3, -16 + 4), // height
  jal15_label(draw_solid_box) // fill/clear screen

label(set_video_mode_success)
  li(r0, 0),
  j_label(set_video_mode_done)

label(set_video_mode_err)
  li(r0, -1),

label(set_video_mode_done)
  lw(r1, sp, 0),
  lw(r2, sp, 2),
  lw(r3, sp, 4),
  lw(r4, sp, 6),
  lw(r5, sp, 8),
  last(10),

label(set_video_mode_default_palette) // constants
  // {RRRRR,GGGGG,BBBBB}
  const16(0x7FFF), // 15 White
  const16(0x7FE0), // 14 Bright Yellow
  const16(0x7C1F), // 13 Bright Magenta
  const16(0x7C00), // 12 Bright Red
  const16(0x03FF), // 11 Bright Cyan
  const16(0x03E0), // 10 Bright Green
  const16(0x001F), //  9 Bright Blue
  const16(0x2D6B), //  8 Dark Gray
  const16(0x56B5), //  7 Bright Gray
  const16(0x56A0), //  6 Yellow
  const16(0x5415), //  5 Magenta
  const16(0x5400), //  4 Red
  const16(0x02B5), //  3 Cyan
  const16(0x02A0), //  2 Green
  const16(0x0015), //  1 Blue
  const16(0x0000), //  0 Black

label(video_mode_params_320x240x1bpp) // constants
//const16(0x0000), //  +0: address (in logical data space) of video buffer
  const16(0x0140), //  +2: width in pixels (equal to (5 << sh), where 6 <= sh <= 7)
  const16(0x00F0), //  +4: height in pixels
  const16(0x0101), //  +6: colors - 1;
                   //  +7: bits per pixel = log2(colors)
  const16(0x0300), //  +8: log2(bits per pixel);
                   //  +9: log2(pixels per byte)
  const16(0x0708), // +10: pixels per byte;
                   // +11: pixels per byte - 1
  const16(0x0028), // +12: width in bytes
  const16(0x0003), // +14: sh - log2(pixels per byte) (see sh in width comment);
                   // +15: ???

label(video_mode_params_320x240x2bpp) // constants
//const16(0x0000), //  +0: address (in logical data space) of video buffer
  const16(0x0140), //  +2: width in pixels (equal to (5 << sh), where 6 <= sh <= 7)
  const16(0x00F0), //  +4: height in pixels
  const16(0x0203), //  +6: colors - 1;
                   //  +7: bits per pixel = log2(colors)
  const16(0x0201), //  +8: log2(bits per pixel);
                   //  +9: log2(pixels per byte)
  const16(0x0304), // +10: pixels per byte;
                   // +11: pixels per byte - 1
  const16(0x0050), // +12: width in bytes
  const16(0x0004), // +14: sh - log2(pixels per byte) (see sh in width comment);
                   // +15: ???

label(video_mode_params_320x240x4bpp) // constants
//const16(0x0000), //  +0: address (in logical data space) of video buffer
  const16(0x0140), //  +2: width in pixels (equal to (5 << sh), where 6 <= sh <= 7)
  const16(0x00F0), //  +4: height in pixels
  const16(0x040F), //  +6: colors - 1;
                   //  +7: bits per pixel = log2(colors)
  const16(0x0102), //  +8: log2(bits per pixel);
                   //  +9: log2(pixels per byte)
  const16(0x0102), // +10: pixels per byte;
                   // +11: pixels per byte - 1
  const16(0x00A0), // +12: width in bytes
  const16(0x0005), // +14: sh - log2(pixels per byte) (see sh in width comment);
                   // +15: ???

label(video_mode_params_ptrs) // constants
  const16(video_mode_params_320x240x1bpp * 2), // VGA_MODE_320X240X1BPP
  const16(video_mode_params_320x240x2bpp * 2), // VGA_MODE_320X240X2BPP_WARM
  const16(video_mode_params_320x240x2bpp * 2), // VGA_MODE_320X240X2BPP_COOL
  const16(video_mode_params_320x240x4bpp * 2), // VGA_MODE_320X240X4BPP

label(video_mode_params_dt_ptr) // non-const
  const16(0x0000), // address (in logical data space) of gfx mode parameter area

#undef MODULE
