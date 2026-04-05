/*
Copyright (c) 2026, Alexey Frunze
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
 * PS/2 keyboard.
 */

/*
 * TBD:
 *
 * ? LED on/off
 */

typedef enum bit [1:0]
{
  PS2_KBD_IDLE      = 'd0,
  PS2_KBD_START_BIT = 'd1,
  PS2_KBD_DATA_BITS = 'd2,
  PS2_KBD_STOP_BIT  = 'd3
} Ps2KeyboardState;

module Ps2Keyboard
#(
  parameter CLK_RATE,
            FIFO_LENGTH = 1
)
(
  input clk,
  input rst,

  inout ps2_clk,
  inout ps2_data,

  input rx_ready,
  output [7:0] rx_data,
  output logic rx_valid
);

  localparam MAX_CLK_RATE = 33_333; // 33.3(3) KHz
  localparam MIN_CLK_PER_PERIOD = CLK_RATE / MAX_CLK_RATE; // ~30 microseconds
  localparam MIN_CLK_PER_QUARTER_PERIOD = MIN_CLK_PER_PERIOD / 4; // ~7 microseconds

  localparam MIN_CLK_RATE = 9_900; // 9.9 KHz
  localparam MAX_CLK_PER_PERIOD = CLK_RATE / MIN_CLK_RATE; // ~101 microseconds

  logic clk_meta, clk_safe, clk_last, data_meta, data_safe;
  logic [1:0] state;
  logic [15:0] clk_count;
  logic [3:0] bit_count;
  logic [8:0] shift_reg;
  logic running_parity;
  /*
   * The FIFO has space for the power of two greater than
   * `FIFO_LENGTH` bytes. That is, there's always at least
   * one vacant byte slot in the FIFO.
   */
  logic [7:0] fifo [0:(2**$clog2(FIFO_LENGTH+1))-1];
  logic [$clog2(FIFO_LENGTH+1)-1:0] fifo_write_idx, fifo_read_idx, fifo_cnt;

  logic [1:0] next_state;

  wire clock_fall = clk_last & !clk_safe;
  wire too_early_for_clock_fall = clk_count < MIN_CLK_PER_QUARTER_PERIOD - 1;
  wire data_sample_reached = clk_count == MIN_CLK_PER_QUARTER_PERIOD - 1;
  wire max_period_reached = clk_count == MAX_CLK_PER_PERIOD - 1;

  // TBD??? Simplify/compact the logic?
  always_comb begin
    next_state = state;
    case (state)
      PS2_KBD_IDLE:
        if (clock_fall)
          next_state = PS2_KBD_START_BIT;
      PS2_KBD_START_BIT:
        if (data_sample_reached && data_safe)
          next_state = PS2_KBD_IDLE; // Idle if start bit = 1
        else if (clock_fall) begin
          if (too_early_for_clock_fall)
            next_state = PS2_KBD_IDLE; // Idle if clock falls too soon
          else
            next_state = PS2_KBD_DATA_BITS;
        end else if (max_period_reached)
          next_state = PS2_KBD_IDLE; // Idle if no clock fall for too long
      PS2_KBD_DATA_BITS:
        if (clock_fall) begin
          if (too_early_for_clock_fall)
            next_state = PS2_KBD_IDLE; // Idle if clock falls too soon
          else if (bit_count == 9)
            next_state = PS2_KBD_STOP_BIT;
        end else if (max_period_reached)
          next_state = PS2_KBD_IDLE; // Idle if no clock fall for too long
      PS2_KBD_STOP_BIT:
        if (data_sample_reached && (!data_safe || !running_parity))
          next_state = PS2_KBD_IDLE; // Idle if stop bit = 0 or even parity
        else if (clock_fall) begin
          if (too_early_for_clock_fall)
            next_state = PS2_KBD_IDLE; // Idle if clock falls too soon
          else
            next_state = PS2_KBD_START_BIT;
        end else if (max_period_reached)
          next_state = PS2_KBD_IDLE; // Idle if no clock fall for too long
    endcase
  end

  always_ff @(posedge clk or posedge rst) begin
    if (rst)
      state <= PS2_KBD_IDLE;
    else
      state <= next_state;

    if (rst)
      clk_count <= '0;
    else if (next_state != state ||
             (state == PS2_KBD_DATA_BITS && clock_fall))
      clk_count <= '0;
    else
      clk_count <= clk_count + 1'b1;

    if (rst);
    else if (state == PS2_KBD_START_BIT && next_state == PS2_KBD_DATA_BITS)
      running_parity <= '0;
    else if (state == PS2_KBD_DATA_BITS && data_sample_reached)
      running_parity <= running_parity ^ data_safe;

    if (rst);
    else if (state == PS2_KBD_DATA_BITS) begin
      if (data_sample_reached)
        bit_count <= bit_count + 1'b1;
    end else
      bit_count <= '0;

    if (rst) begin
      /*
       * Setting all queued input values to 0 to avoid
       * detecting false transitions from 1 to 0.
       */
      clk_meta <= '0;
      clk_safe <= '0;
      clk_last <= '0;
      data_meta <= '0;
      data_safe <= '0;
    end else begin
      clk_meta <= ps2_clk;
      clk_safe <= clk_meta;
      clk_last <= clk_safe;
      data_meta <= ps2_data;
      data_safe <= data_meta;
    end

    if (rst);
    else if (state == PS2_KBD_DATA_BITS && data_sample_reached)
      shift_reg <= { data_safe, shift_reg[8:1] };

    if (rst) begin
      fifo_write_idx <= '0;
      fifo_read_idx <= '0;
      fifo_cnt <= '0;
      rx_valid <= '0;
    end else if (state == PS2_KBD_STOP_BIT &&
                 data_sample_reached && data_safe && running_parity) begin
      if (fifo_cnt < FIFO_LENGTH) begin
        /*
         * There are fewer than `FIFO_LENGTH` bytes in the FIFO,
         * so another one can be stored there.
         */
        fifo[fifo_write_idx] <= shift_reg[7:0];
        fifo_write_idx <= fifo_write_idx + 1'b1;
        if (rx_ready) begin
          /*
           * One byte is being written to the FIFO and another
           * is going to be read from the FIFO immediately.
           * This doesn't change the count of bytes, `fifo_cnt`,
           * in the FIFO, only advances `fifo_write_idx` and
           * `fifo_read_idx`.
           */
          fifo_read_idx <= fifo_read_idx + 1'b1;
          rx_valid <= (fifo_cnt != 1'b0);
        end else begin
          /*
           * One byte is being written to the FIFO and no byte
           * is going to be read from the FIFO immediately.
           * This needs `fifo_write_idx` and `fifo_cnt` advanced.
           */
          fifo_cnt <= fifo_cnt + 1'b1;
          rx_valid <= '1;
        end
      end else if (rx_ready) begin
        /*
         * There are `FIFO_LENGTH` bytes in the FIFO and we can
         * store one more byte in the FIFO if another one is
         * going to be read from the FIFO immediately (recall that
         * there's always space for one more byte beyond `FIFO_LENGTH`).
         *
         * This doesn't change the count of bytes, `fifo_cnt`,
         * in the FIFO, only advances `fifo_write_idx` and
         * `fifo_read_idx`.
         */
        fifo[fifo_write_idx] <= shift_reg[7:0];
        fifo_write_idx <= fifo_write_idx + 1'b1;
        fifo_read_idx <= fifo_read_idx + 1'b1;
        rx_valid <= '1;
      end
    end else if (rx_ready & rx_valid) begin
      fifo_read_idx <= fifo_read_idx + 1'b1;
      fifo_cnt <= fifo_cnt - 1'b1;
      rx_valid <= (fifo_cnt != 1'b1);
    end
  end

  assign rx_data = fifo[fifo_read_idx];

  assign ps2_clk = 1'bz;
  assign ps2_data = 1'bz;

endmodule

module Ps2KeyboardAdapter
#(
  parameter CLK_RATE,
            BASE_ADDR,
            RX_FIFO_LENGTH = 1
)
(
  input clk,
  input rst,

  inout ps2_clk,
  inout ps2_data,

  /*
   * addr=BASE_ADDR+0: r/w, PS/2 keyboard data reg
   * addr=BASE_ADDR+1: r-o, PS/2 keyboard status reg: bit0=rx_valid
   */
  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we
);

  wire [7:0] rx_data;
  wire rx_valid;
  wire [15:0] status = {8'b0, 7'b0, rx_valid};

  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  Ps2Keyboard #(.CLK_RATE(CLK_RATE),
                .FIFO_LENGTH(RX_FIFO_LENGTH)) ps2kbdrx
  (
    .clk(clk),
    .rst(rst),

    .ps2_clk(ps2_clk),
    .ps2_data(ps2_data),

    .rx_ready(cs && oe && addr[7:0] == `PS2_KBD_REG_DATA),
    .rx_data(rx_data),
    .rx_valid(rx_valid)
  );

  assign iodata = (cs && oe && addr[7:0] == `PS2_KBD_REG_DATA)
                  ? {8'b0, rx_data}
                  : ((cs && oe && addr[7:0] == `PS2_KBD_REG_STATUS)
                     ? status
                     : {16{1'bz}});

endmodule
