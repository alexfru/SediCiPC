/*
  Copyright (c) 2025-2026, Alexey Frunze
  2-clause BSD license.
*/

#undef MODULE
#define MODULE draw_line

// Draws a line of a given color in the current graphics mode.
//
// The line must fit on the screen.
// The color must not exceed the maximum for the current graphics mode.
// IOW, no error checking.
//
// ins:
//   r0 = x1
//   r1 = y1
//   r2 = x2
//   r3 = y2
//   r4 = color
label(draw_line)
  addi(sp, sp, -34),
//  sw(r?, sp, 32), // cnt
//  sw(r?, sp, 30), // y
//  sw(r?, sp, 28), // x
//  sw(r?, sp, 26), // domy
//  sw(r?, sp, 24), // domx
//  sw(r?, sp, 22), // shortest
//  sw(r?, sp, 20), // longest
//  sw(r?, sp, 18), // sgny
//  sw(r?, sp, 16), // absy
//  sw(r?, sp, 14), // sgnx
//  sw(r?, sp, 12), // absx
  sw(r5, sp, 10),
  sw(r4, sp, 8), // color
  sw(r3, sp, 6), // y2
  sw(r2, sp, 4), // x2
  sw(r1, sp, 2), // y1
  sw(r0, sp, 0), // x1

  sw(r0, sp, 28), // x = x1
  sw(r1, sp, 30), // y = y1

  sub(r2, r0), // r2 = absx = x2 - x1
  jc_label(draw_line_sgnx_neg)
  mov(r0, r2), // r0 = x2 - x1
  jz_label(draw_line_absx_sgnx_done) // r0 = sgnx = 0
  li(r0, 1), // r0 = sgnx = +1
  j_label(draw_line_absx_sgnx_done)
label(draw_line_sgnx_neg)
  neg(r2), // r2 = absx = x1 - x2
  li(r0, -1), // r0 = sgnx = -1
label(draw_line_absx_sgnx_done)
  sw(r2, sp, 12), // absx
  sw(r0, sp, 14), // sgnx

  sub(r3, r1), // r3 = absy = y2 - y1
  jc_label(draw_line_sgny_neg)
  mov(r1, r3), // r1 = y2 - y1
  jz_label(draw_line_absy_sgny_done) // r1 = sgny = 0
  li(r1, 1), // r1 = sgny = +1
  j_label(draw_line_absy_sgny_done)
label(draw_line_sgny_neg)
  neg(r3), // r3 = absy = y1 - y2
  li(r1, -1), // r1 = sgny = -1
label(draw_line_absy_sgny_done)
  sw(r3, sp, 16), // absy
  sw(r1, sp, 18), // sgny

  or(r1, r1),
  js_label(draw_line_reverse_direction) // sgny < 0
  jnz_label(draw_line_original_direction) // sgny > 0
  or(r0, r0),
  jns_label(draw_line_original_direction) // sgnx >= 0
label(draw_line_reverse_direction)
  lw(r4, sp, 4), // x2
  lw(r5, sp, 6), // y2
  sw(r4, sp, 28), // x = x2
  sw(r5, sp, 30), // y = y2
  neg(r0), // sgnx = -sgnx
  neg(r1), // sgny = -sgny
  sw(r0, sp, 14), // sgnx
  sw(r1, sp, 18), // sgny
label(draw_line_original_direction)

  or(r1, r1),
  jnz_label(draw_line_non_horizontal) // sgny != 0
  // draw_horizontal_line(x, y, absx + 1, color)
  lw(r0, sp, 28), // r0 = x
  lw(r1, sp, 30), // r1 = y
  addi(r2, r2, 1), // r2 = width = absx + 1
  li(r3, 1), // r3 = height = 1
  lw(r4, sp, 8), // r4 = color
  jal15_label(draw_solid_box)
  j_label(draw_line_done)
label(draw_line_non_horizontal)
  or(r0, r0),
  jnz_label(draw_line_non_vertical) // sgnx != 0
  // draw_vertical_line(x, y, absy + 1, color)
  lw(r0, sp, 28), // r0 = x
  lw(r1, sp, 30), // r1 = y
  li(r2, 1), // r2 = width = 1
  addi(r3, r3, 1), // r3 = height = absy + 1
  lw(r4, sp, 8), // r4 = color
  jal15_label(draw_solid_box)
  j_label(draw_line_done)
label(draw_line_non_vertical)

  cmp(r2, r3), // absx >= absy ?
  jc_label(draw_line_absx_less_absy) // absx < absy
  sw(r2, sp, 20), // longest = absx
  sw(r3, sp, 22), // shortest = absy
  sw(r0, sp, 24), // domx = sgnx (!= 0)
  li(r5, 0),
  sw(r5, sp, 26), // domy = 0
  j_label(draw_line_long_short_done)
label(draw_line_absx_less_absy)
  sw(r3, sp, 20), // longest = absy
  sw(r2, sp, 22), // shortest = absx
  sw(r1, sp, 26), // domy = sgny = 1
  li(r5, 0),
  sw(r5, sp, 24), // domx = 0
label(draw_line_long_short_done)

  lw(r3, sp, 20), // longest
  addi(r5, r3, 1),
  sw(r5, sp, 32), // cnt = longest + 1
  sri(r3, 1), // r3 = slope = longest / 2

  lw(r0, sp, 28), // x
  lw(r1, sp, 30), // y
  lw(r2, sp, 8), // color

label(draw_line_loop)
  jal15_label(set_pixel)
  lw(r4, sp, 22), // r4 = shortest
  lw(r5, sp, 20), // r5 = longest
  add(r3, r4), // r3 = slope += shortest
  cmp(r3, r5), // slope >= longest ?
  jc_label(draw_line_slope_less_longest) // slope < longest
  lw(r4, sp, 14), // r4 = sgnx
  sub(r3, r5), // r3 = slope -= longest
  add(r0, r4), // x += sgnx
  addi(r1, r1, 1), // y += /*sgny*/1
  j_label(draw_line_loop_decrement)
label(draw_line_slope_less_longest)
  lw(r4, sp, 24), // r4 = domx
  lw(r5, sp, 26), // r5 = domy
  add(r0, r4), // r0 = x += domx
  add(r1, r5), // r1 = y += domy
label(draw_line_loop_decrement)
  lw(r5, sp, 32), // r5 = cnt
  addi(r5, r5, -1),
  sw(r5, sp, 32), // cnt -= 1
  jnz_label(draw_line_loop)

label(draw_line_done)
  lw(r0, sp, 0),
  lw(r1, sp, 2),
  lw(r2, sp, 4),
  lw(r3, sp, 6),
  lw(r4, sp, 8),
  lw(r5, sp, 10),
  last(34),

#if 0
void line(unsigned x1, unsigned y1, unsigned x2, unsigned y2, unsigned char color)
{
  unsigned absx, absy, longest, shortest, cnt, slope;
  int sgnx, sgny, domx, domy;

  absx = x2 - x1;
  if (x2 >= x1) {
    sgnx = absx > 0;
  } else {
    absx = -absx;
    sgnx = -1;
  }

  absy = y2 - y1;
  if (y2 >= y1) {
    sgny = absy > 0;
  } else {
    absy = -absy;
    sgny = -1;
  }

  /*
   * There are generally 8 directions from the starting point
   * at x1, y1. We want to reduce them to 4 in order for the
   * result not to depend on whether we're drawing the line
   * from x1, y1 towards x2, y2 or the other way around.
   * We will transform directions 4 through 7 to directions
   * 0 to 3.
   *
   * 0
   *  +-----------------------> x
   *  |
   *  |       5   6   7
   *  |        ^  ^  ^
   *  |         \ | /
   *  |          \|/
   *  | 4 <----(x1,y1)-----> 0
   *  |          /|\
   *  |         / | \
   *  |        v  v  v
   *  |       3   2   1
   *  v
   *
   *  y        4 --> 0
   *           5 --> 1
   *           6 --> 2
   *           7 --> 3
   */
  if (sgny < 0 || (sgny == 0 && sgnx < 0))
  {
    // Start from the other end.
    x1 = x2;
    y1 = y2;
    // And flip the direction.
    sgnx = -sgnx;
    sgny = -sgny;
  }

  // Use optimized horizontal or vertical implementations.
  if (sgny == 0) {
    // N.B. x1 <= x2 because we change direction 4 to 0.
    draw_horizontal_line(x1, y1, absx + 1, color);
    return;
  } else if (sgnx == 0) {
    // N.B. y1 <= y2 because we change direction 6 to 2.
    draw_vertical_line(x1, y1, absy + 1, color);
    return;
  }

  // N.B. true beyond this point: sgny > 0, sgnx != 0.

  if (absx >= absy) {
    longest = absx;
    shortest = absy;
    domx = sgnx; // dominant axis is x
    domy = 0;
  } else {
    longest = absy;
    shortest = absx;
    domy = /*sgny*/1; // dominant axis is y
    domx = 0;
  }

  cnt = longest + 1;
  slope = longest / 2;

  do
  {
    set_pixel(x1, y1, color);
    if ((slope += shortest) >= longest) {
      slope -= longest;
      // Advance in the general direction along both axes.
      x1 += sgnx;
      y1 += /*sgny*/1;
    } else {
      // Advance along the dominant axis.
      x1 += domx;
      y1 += domy;
    }
  } while (--cnt);
}
#endif

#undef MODULE
