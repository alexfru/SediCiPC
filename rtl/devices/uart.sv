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
 * Basic UART.
 */

/*
 * TBD:
 *
 * + UART RX FIFO
 * - UART TX FIFO
 * - UART interrupts (received a byte, can transmit a byte, FIFO nearly empty/full)
 * ? UART automatic baud detection
 */

`include "hwregs.vh"

typedef enum bit [1:0]
{
  UART_IDLE      = 'd0,
  UART_START_BIT = 'd1,
  UART_DATA_BITS = 'd2,
  UART_STOP_BIT  = 'd3
} UartState;

module UartTx
#(
  parameter CLK_RATE,
            BAUD_RATE = 115_200
)
(
  input clk,
  input rst,

  input [7:0] tx_data,
  input tx_valid,
  output logic tx_ready,

  output logic tx
);

  localparam CLK_PER_BAUD = CLK_RATE / BAUD_RATE;

  logic [1:0] state;
  logic [15:0] clk_count;
  logic [2:0] bit_count;
  logic [7:0] shift_reg;

  logic [1:0] next_state;

  always_comb begin
    next_state = state;
    case (state)
      UART_IDLE:
        if (tx_valid)
          next_state = UART_START_BIT;
      UART_START_BIT:
        if (clk_count == CLK_PER_BAUD - 1)
          next_state = UART_DATA_BITS;
      UART_DATA_BITS:
        if (clk_count == CLK_PER_BAUD - 1 && bit_count == 3'd7)
          next_state = UART_STOP_BIT;
      UART_STOP_BIT:
        if (clk_count == CLK_PER_BAUD - 1)
          next_state = UART_IDLE;
    endcase
  end

  always_ff @(posedge clk or posedge rst) begin
    if (rst)
      state <= UART_IDLE;
    else
      state <= next_state;

    if (rst)
      tx_ready <= '0;
    else if (state == UART_IDLE)
      tx_ready <= !tx_valid;
    else if (state == UART_STOP_BIT && clk_count == CLK_PER_BAUD - 1)
      tx_ready <= '1;

    if (rst);
    else if (state == UART_IDLE && tx_valid)
      shift_reg <= tx_data;
    else if (state == UART_DATA_BITS && clk_count == CLK_PER_BAUD - 1)
      shift_reg <= shift_reg >> 1;

    if (rst)
      clk_count <= '0;
    else if (clk_count == CLK_PER_BAUD - 1 || next_state != state)
      clk_count <= '0;
    else
      clk_count <= clk_count + 1'b1;

    if (rst);
    else if (state == UART_DATA_BITS) begin
      if (clk_count == CLK_PER_BAUD - 1)
        bit_count <= bit_count + 1'b1;
    end else
      bit_count <= '0;

    if (rst)
      tx <= '1;
    else
      case (state)
        UART_IDLE, UART_STOP_BIT:
          tx <= '1;
        UART_START_BIT:
          tx <= '0;
        UART_DATA_BITS:
          tx <= shift_reg[0];
      endcase
  end

endmodule

module UartRx
#(
  parameter CLK_RATE,
            BAUD_RATE = 115_200,
            FIFO_LENGTH = 1
)
(
  input clk,
  input rst,

  input rx,

  input rx_ready,
  output [7:0] rx_data,
  output logic rx_valid
);

  localparam CLK_PER_BAUD = CLK_RATE / BAUD_RATE;

  logic meta, safe, last;
  logic [1:0] state;
  logic [15:0] clk_count;
  logic [2:0] bit_count;
  logic [7:0] shift_reg;
  /*
   * The FIFO has space for the power of two greater than
   * `FIFO_LENGTH` bytes. That is, there's always at least
   * one vacant byte slot in the FIFO.
   */
  logic [7:0] fifo [0:(2**$clog2(FIFO_LENGTH+1))-1];
  logic [$clog2(FIFO_LENGTH+1)-1:0] fifo_write_idx, fifo_read_idx, fifo_cnt;

  logic [1:0] next_state;

  always_comb begin
    next_state = state;
    case (state)
      UART_IDLE:
        /*
         * If a transition from 1 to 0, that is, a start bit
         * is detected, proceed to receiving the data.
         */
        if (last & !safe)
          next_state = UART_START_BIT;
      UART_START_BIT:
        if (clk_count == CLK_PER_BAUD - 1)
          next_state = UART_DATA_BITS;
      UART_DATA_BITS:
        if (clk_count == CLK_PER_BAUD - 1 && bit_count == 3'd7)
          next_state = UART_STOP_BIT;
      UART_STOP_BIT:
        /*
         * Proceed to the next state early.
         * This helps with frequency mismatch on both ends.
         */
        if (clk_count == CLK_PER_BAUD / 2 - 1)
          next_state = UART_IDLE;
    endcase
  end

  always_ff @(posedge clk or posedge rst) begin
    if (rst)
      state <= UART_IDLE;
    else
      state <= next_state;

    if (rst)
      clk_count <= '0;
    else if (clk_count == CLK_PER_BAUD - 1 || next_state != state)
      clk_count <= '0;
    else
      clk_count <= clk_count + 1'b1;

    if (rst);
    else if (state == UART_DATA_BITS) begin
      if (clk_count == CLK_PER_BAUD - 1)
        bit_count <= bit_count + 1'b1;
    end else
      bit_count <= '0;

    // Sample rx in the middle of the baud.
    if (rst) begin
      /*
       * Setting all queued input values to 0 to avoid
       * detecting false transitions from 1 to 0.
       */
      meta <= '0;
      safe <= '0;
      last <= '0;
    end else begin
      meta <= rx;
      safe <= meta;
      last <= safe;
    end
    if (rst);
    else if (state == UART_DATA_BITS && clk_count == CLK_PER_BAUD / 2 - 1)
      shift_reg <= { safe, shift_reg[7:1] };

    if (rst) begin
      fifo_write_idx <= '0;
      fifo_read_idx <= '0;
      fifo_cnt <= '0;
      rx_valid <= '0;
    end else if (state == UART_STOP_BIT && next_state == UART_IDLE) begin
      // TBD???: check that the stop bit is actually 1.
      if (fifo_cnt < FIFO_LENGTH) begin
        /*
         * There are fewer than `FIFO_LENGTH` bytes in the FIFO,
         * so another one can be stored there.
         */
        fifo[fifo_write_idx] <= shift_reg;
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
        fifo[fifo_write_idx] <= shift_reg;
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

endmodule

module UartAdapter
#(
  parameter CLK_RATE,
            BAUD_RATE = 115_200,
            BASE_ADDR,
            RX_FIFO_LENGTH = 1
)
(
  input clk,
  input rst,

  input uart_rx,
  output uart_tx,

  /*
   * addr=BASE_ADDR+0: r/w, UART data reg
   * addr=BASE_ADDR+1: r-o, UART status reg: bit1=tx_ready, bit0=rx_valid
   */
  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we
);

  wire [7:0] rx_data;
  wire rx_valid, tx_ready;
  wire [15:0] status = {8'b0, 6'b0, tx_ready, rx_valid};

  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  UartTx #(.CLK_RATE(CLK_RATE), .BAUD_RATE(BAUD_RATE)) uarttx
  (
    .clk(clk),
    .rst(rst),

    .tx_data(iodata[7:0]),
    .tx_valid(cs && we && addr[7:0] == `UART_REG_DATA),
    .tx_ready(tx_ready),

    .tx(uart_tx)
  );

  UartRx #(.CLK_RATE(CLK_RATE), .BAUD_RATE(BAUD_RATE),
           .FIFO_LENGTH(RX_FIFO_LENGTH)) uartrx
  (
    .clk(clk),
    .rst(rst),

    .rx(uart_rx),

    .rx_ready(cs && oe && addr[7:0] == `UART_REG_DATA),
    .rx_data(rx_data),
    .rx_valid(rx_valid)
  );

  assign iodata = (cs && oe && addr[7:0] == `UART_REG_DATA)
                  ? {8'b0, rx_data}
                  : ((cs && oe && addr[7:0] == `UART_REG_STATUS)
                     ? status
                     : {16{1'bz}});

endmodule
