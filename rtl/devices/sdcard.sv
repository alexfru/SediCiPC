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
 * SD card.
 */

/*
 * TBD:
 *
 * ? MMC card support
 * - limit CMD0 loop: currently infinite
 * - writes
 * ? H/W CRC7 (& CRC16?) computing for reads and writes
 * - detect card removal/(re)insertion
 * ? test with more cards, debug error conditions
 */

`ifndef SDCARD_REG_STATUS
`define SDCARD_REG_STATUS        'd0
`define SDCARD_REG_CMD           'd1
`define SDCARD_REG_DATA          'd2
`define SDCARD_REG_ERROR         'd3
`define SDCARD_REG_CAPACITY15_0  'd4
`define SDCARD_REG_CAPACITY31_16 'd5
`define SDCARD_REG_ADDR15_0      'd6
`define SDCARD_REG_ADDR31_16     'd7
`endif

module SDCard
(
  input reset,
  input clk, // Up to 50 MHz

  output logic card_cs,
  output logic card_mosi,
  input card_miso,
  output logic card_clk,

  output ready, // Ready for reading or writing
  output logic [31:0] capacity, // Capacity in 512-byte blocks/sectors
  input [31:0] address, // Ordinal number of 512-byte block/sector to read/write
  output logic [15:0] error,

  input rd, // Request block/sector read
  output logic [7:0] dout,
  output logic dout_valid,
  input dout_ready, // `dout` consumed

  output [5:0] debug_state // For troubleshooting: current state
);

  enum logic [5:0] {
    RESET,
    READY,
    INIT,

    CMD0, CMD0_CHECK_R1,
    CMD8, CMD8_RECEIVE_R7, CMD8_STUCK, CMD8_CHECK_R7,
    CMD55, CMD55_CHECK_R1,
    ACMD41, ACMD41_CHECK_R1,
    CMD58, CMD58_RECEIVE_R3, CMD58_CHECK_R3,
    CMD16, CMD16_CHECK_R1,

    // 0x12, 0x13, 0x14
    CMD9, CMD9_CHECK_R1, CMD9_WAIT_FOR_START_BLOCK_TOKEN,
      // 0x15
      CMD9_CHECK_START_BLOCK_TOKEN,
      // 0x16, 0x17, 0x18, 0x19, 0x1A
      CMD9_READ1, CMD9_READ1_DONE, CMD9_READ2, CMD9_READ2_DONE, CMD9_READ3,
      // 0x1B, 0x1C
      CMD9_READ3_DONE, CMD9_SHIFT_CAPACITY,

    // 0x1D, 0x1E, 0x1F
    READ_BLOCK, READ_BLOCK_CHECK_R1, READ_BLOCK_WAIT_FOR_START_BLOCK_TOKEN,
      // 0x20, 0x21
      READ_BLOCK_CHECK_START_BLOCK_TOKEN, READ_BLOCK_READ1,
      // 0x22, 0x23
      READ_BLOCK_READ1_DONE, READ_BLOCK_DONE,

    SEND_CMD, SEND_CMD_CLK1, SEND_CMD_NO_BITS,
    WAIT_FOR_CMD_RESPONSE, WAIT_FOR_CMD_RESPONSE_CLK0,

    RECEIVE_REST_OF_RESPONSE, RECEIVE_REST_OF_RESPONSE_CLK0,

    SEND_TRAILING_CLOCKS, SEND_TRAILING_CLOCKS1, SEND_TRAILING_CLOCKS0

//    , LAST
  } state, return_state;

  /*
   * This counter lowers I/O speed during initialization
   * to `clk`/128 (on every 64th `clk` we drive card's clock
   * state to low or high, so the full clock cycle is 1/128th
   * of `clk` and not 1/64th).
   * With `clk` up to 50 MHz, this yields card's clock of
   * less than 400 KHz, as it should be.
   */
  logic [5:0] clk_div_cnt;

  logic [47:0] cmd_or_response;
  logic [5:0] bit_cnt;
  logic trailing_clocks_needed; // for SEND_CMD and RECEIVE_REST_OF_RESPONSE

  logic version2;
  logic high_capacity;

  logic csd_version2;
  logic [3:0] read_block_len;
  logic [3:0] c_size_shift;

  logic use_undivided_clk;

  logic [9:0] byte_cnt; // for READ_BLOCK, WRITE_BLOCK

  localparam RESET_CNT = (0 ? 36 : 1) * 400 * 2; // >= 36 milliseconds
  localparam INIT_CNT = 400 * 2; // 400 >= 74 and also >= 1 millisecond
  let max(a, b) = (a >= b) ? a : b;
  logic [$clog2(max(RESET_CNT, INIT_CNT)-1)-1:0] reset_cnt;

  assign debug_state = state[4:0];
  assign ready = (state == READY);

  always_ff @(posedge clk or posedge reset)
    if (reset) begin
      card_cs <= '1;
      card_mosi <= '1;
      card_clk <= '0;
      state <= RESET;
      return_state <= RESET;
      clk_div_cnt <= '0;
      reset_cnt <= RESET_CNT - 1;
      cmd_or_response <= '1;
      bit_cnt <= '0;
      trailing_clocks_needed <= '0;
      version2 <= '0;
      high_capacity <= '0;
      csd_version2 <= '0;
      read_block_len <= '0;
      capacity <= '0;
      error <= '0;
      c_size_shift <= '0;
      use_undivided_clk <= '0;
      byte_cnt <= '0;
      dout <= '0;
      dout_valid <= '0;
    end else begin
      clk_div_cnt <= clk_div_cnt + 1'b1;

      if (!clk_div_cnt | use_undivided_clk) begin
        case (state)
          RESET: begin
            reset_cnt <= reset_cnt - 1'b1;
            if (reset_cnt == '0) begin
              card_cs <= '0;
              state <= INIT;
              reset_cnt <= INIT_CNT - 1;
            end
          end

          INIT: begin
            /*
             * Generate card clocks for max(1 millisecond, 74 clocks)
             * before sending CMD0.
             */
            card_clk <= !card_clk;
            reset_cnt <= reset_cnt - 1'b1;
            if (reset_cnt == '0) begin
              state <= CMD0;
              byte_cnt <= 128; // May need to repeat CMD0 a few times.
            end
          end

          CMD0: begin
            // Reset card.
            cmd_or_response <= 48'h40_00_00_00_00_95;
            bit_cnt <= 48;
            trailing_clocks_needed <= '1;
            return_state <= CMD0_CHECK_R1;
            state <= SEND_CMD;
            byte_cnt <= byte_cnt - 1'b1;
          end

          CMD0_CHECK_R1:
            if (cmd_or_response[7:0] == 'h01)
              state <= CMD8;
            else if (byte_cnt)
              state <= CMD0;

          CMD8: begin
            // Send VHS=1 for 2.7-3.6 V, check pattern = 8'hAA.
            cmd_or_response <= 48'h48_00_00_01_AA_87;
            bit_cnt <= 48;
            return_state <= CMD8_RECEIVE_R7;
            state <= SEND_CMD;
          end

          CMD8_RECEIVE_R7:
            if (cmd_or_response[2]) begin
              // Illegal command. Therefore, version 1.X, standard capacity.
              return_state <= CMD55;
              state <= SEND_TRAILING_CLOCKS;
            end else if (cmd_or_response[7:0] == 'h01) begin
              version2 <= '1;
              bit_cnt <= 32; // 4 more bytes of response R7
              trailing_clocks_needed <= '1;
              return_state <= CMD8_CHECK_R7;
              state <= RECEIVE_REST_OF_RESPONSE;
            end else begin
              // Some other error. Ideally, trailing clocks are needed here.
              return_state <= CMD8_STUCK;
              state <= SEND_TRAILING_CLOCKS;
            end

          CMD8_STUCK: /* Intentionally, nothing here. */;

          CMD8_CHECK_R7:
            // Response should include requested VHS and check pattern.
            if (cmd_or_response[11:0] == 'h01_AA)
              state <= CMD55;

          CMD55: begin
            // CMD55 precedes all ACMD's, it's essentially their part.
            cmd_or_response <= 48'h77_00_00_00_00_65;
            bit_cnt <= 48;
            trailing_clocks_needed <= '1;
            return_state <= CMD55_CHECK_R1;
            state <= SEND_CMD;
          end

          CMD55_CHECK_R1:
            if (cmd_or_response[7:0] == 'h01)
              state <= ACMD41;

          ACMD41: begin
            /*
             * Send HCS=1 to indicate high/extended capacity support,
             * initialize card.
             */
            cmd_or_response <= 48'h69_40_00_00_00_77;
            bit_cnt <= 48;
            trailing_clocks_needed <= '1;
            return_state <= ACMD41_CHECK_R1;
            state <= SEND_CMD;
          end

          ACMD41_CHECK_R1:
            // If card is "idle", repeat ACMD41. Proceed otherwise.
            if (cmd_or_response[7:0] == 'h01)
              state <= CMD55;
            else if (cmd_or_response[7:0] == 'h00)
              state <= version2 ? CMD58 : CMD16;

          CMD58: begin
            // Get card capacity (standard vs high/extended) for version 2.XX.
            cmd_or_response <= 48'h7A_00_00_00_00_FD;
            bit_cnt <= 48;
            return_state <= CMD58_RECEIVE_R3;
            state <= SEND_CMD;
          end

          CMD58_RECEIVE_R3:
            if (cmd_or_response[7:0] == 'h00) begin
              bit_cnt <= 32; // 4 more bytes of response R3
              trailing_clocks_needed <= '1;
              return_state <= CMD58_CHECK_R3;
              state <= RECEIVE_REST_OF_RESPONSE;
            end

          CMD58_CHECK_R3:
            if (cmd_or_response[31]) begin // power-up status=OCR[31]
              high_capacity <= cmd_or_response[30]; // CCS=OCR[30]
              state <= cmd_or_response[30] ? CMD9 : CMD16;
            end

          CMD16: begin
            // Set block length to 512 bytes for standard capacity cards.
            cmd_or_response <= 48'h50_00_00_02_00_15;
            bit_cnt <= 48;
            trailing_clocks_needed <= '1;
            return_state <= CMD16_CHECK_R1;
            state <= SEND_CMD;
          end

          CMD16_CHECK_R1:
            if (cmd_or_response[7:0] == 'h00)
              state <= CMD9;

          CMD9: begin
            // Get CSD to find out actual capacity.
            cmd_or_response <= 48'h49_00_00_00_00_AF;
            bit_cnt <= 48;
            return_state <= CMD9_CHECK_R1;
            state <= SEND_CMD;
          end

          CMD9_CHECK_R1:
            if (cmd_or_response[7:0] == 'h00)
              state <= CMD9_WAIT_FOR_START_BLOCK_TOKEN;

          CMD9_WAIT_FOR_START_BLOCK_TOKEN: begin
            /*
             * N.B. 128-bit CSD is sent as data, similarly to CMD17
             * (with leading start block token and trailing 16-bit CRC),
             * except the data length is 16 bytes, not 512.
             */
            bit_cnt <= 8;
            return_state <= CMD9_CHECK_START_BLOCK_TOKEN;
            state <= RECEIVE_REST_OF_RESPONSE;
          end

          CMD9_CHECK_START_BLOCK_TOKEN:
            state <= (cmd_or_response[7:0] == 'hFE)
                     ? CMD9_READ1
                     : CMD9_WAIT_FOR_START_BLOCK_TOKEN;

          CMD9_READ1: begin
          /*
           * CSD 1.0:
           *   127:126 (2) CSD version (0)
           *    83:80  (4) READ_BL_LEN (valid values: 9-11)
           *    73:62 (12) C_SIZE
           *    49:47  (3) C_SIZE_MULT
           *
           *   capacity in 512-byte blocks/sectors =
           *     (C_SIZE + 1) << (C_SIZE_MULT + READ_BL_LEN - 7)
           *     N.B. 2 <= shift count <= 11
           *
           * CSD 2.0:
           *   127:126 (2) CSD version (1)
           *    69:48 (22) C_SIZE
           *
           *   capacity in 512-byte blocks/sectors =
           *     (C_SIZE + 1) << 10
           */
            bit_cnt <= 48; // bits 127 through 80 of CSD
            return_state <= CMD9_READ1_DONE;
            state <= RECEIVE_REST_OF_RESPONSE;
          end

          CMD9_READ1_DONE:
            if (/*1.0 <= CSD ver <= 2.0*/!cmd_or_response[127 - 80]) begin
              csd_version2 <= cmd_or_response[126 - 80];
              read_block_len <= cmd_or_response[83 - 80 : 80 - 80]; // CSD 1.0
              state <= CMD9_READ2;
            end

          CMD9_READ2: begin
            bit_cnt <= 48; // bits 79 through 32 of CSD
            return_state <= CMD9_READ2_DONE;
            state <= RECEIVE_REST_OF_RESPONSE;
          end

          CMD9_READ2_DONE: begin
            capacity <= (csd_version2
                ? /*C_SIZE*/cmd_or_response[69 - 32 : 48 - 32]
                : {10'b0, /*C_SIZE*/cmd_or_response[73 - 32 : 62 - 32]}) +
              1'b1;
            c_size_shift <= csd_version2
              ? 4'd10
              : (read_block_len +
                 /*C_SIZE_MULT*/cmd_or_response[49 - 32 : 47 - 32] -
                 4'd7);
            state <= CMD9_READ3;
          end

          CMD9_READ3: begin
            bit_cnt <= 48; // bits 31 through 0 of CSD, 16-bit CRC
            trailing_clocks_needed <= '1;
            return_state <= CMD9_READ3_DONE;
            state <= RECEIVE_REST_OF_RESPONSE;
          end

          CMD9_READ3_DONE:
            if (/*trailing 1*/cmd_or_response[0 + 16]) begin
              state <= CMD9_SHIFT_CAPACITY;
            end

          CMD9_SHIFT_CAPACITY:
            // Finalize 512-byte block/sector capacity by shifting.
            if (c_size_shift) begin
              capacity <= {capacity[$bits(capacity)-2:0], 1'b0};
              c_size_shift <= c_size_shift - 1'b1;
            end else begin
              // Initialized, ready for I/O. Use undivided `clk`.
`ifndef UNDEFINED
              use_undivided_clk <= '1;
`endif
              state <= READY;
            end


          READ_BLOCK: begin
            if (high_capacity)
              cmd_or_response <= {8'h51, address, 8'h01}; // TBD!!! CRC7
            else
              cmd_or_response <= {8'h51, address[22:0], 9'b0, 8'h01}; // TBD!!! CRC7
            bit_cnt <= 48;
            return_state <= READ_BLOCK_CHECK_R1;
            state <= SEND_CMD;
          end

          READ_BLOCK_CHECK_R1: begin
            // TBD!!! error handling
            // Error: 0???????
            //         ^^^^^^^
            //         ||||||idle state
            //         |||||erase reset
            //         ||||illegal command
            //         |||CRC error
            //         ||erase sequence error
            //         |address error
            //         parameter error
            error <= { 8'h00, cmd_or_response[7:0] };
            state <= READ_BLOCK_WAIT_FOR_START_BLOCK_TOKEN;
          end

          READ_BLOCK_WAIT_FOR_START_BLOCK_TOKEN: begin
            bit_cnt <= 8;
            return_state <= READ_BLOCK_CHECK_START_BLOCK_TOKEN;
            state <= RECEIVE_REST_OF_RESPONSE;
          end

          READ_BLOCK_CHECK_START_BLOCK_TOKEN:
            if (cmd_or_response[7:0] == 'hFE) begin
              byte_cnt <= 'd514; // 512 bytes of data and 2 bytes of CRC
              state <= READ_BLOCK_READ1;
            end else if (cmd_or_response[7:0] == 'hFF) begin
              state <= READ_BLOCK_WAIT_FOR_START_BLOCK_TOKEN;
            end else begin
              // TBD!!! error handling
              // Data error token: 0000????
              //                       ^^^^
              //                       |||general/unknown error
              //                       ||internal card controller error
              //                       |card ECC failed
              //                       out of range 
              error <= { cmd_or_response[7:0], error[7:0] };
              return_state <= READY;
              state <= SEND_TRAILING_CLOCKS;
            end

          READ_BLOCK_READ1: begin
            bit_cnt <= 8;
            byte_cnt <= byte_cnt - 1'b1;
            return_state <= READ_BLOCK_READ1_DONE;
            state <= RECEIVE_REST_OF_RESPONSE;
          end

          READ_BLOCK_READ1_DONE:
            /*
             * If `dout` is empty, store new data there and
             * continue receiving more data. Otherwise, wait
             * until `dout` is drained and empty again.
             */
            if (!dout_valid) begin
              dout <= cmd_or_response[7:0];
              dout_valid <= '1;
              if (byte_cnt) begin
                state <= READ_BLOCK_READ1;
              end else begin
                return_state <= READ_BLOCK_DONE;
                state <= SEND_TRAILING_CLOCKS;
              end
            end

          READ_BLOCK_DONE:
            if (!dout_valid) begin
              state <= READY;
            end

          SEND_CMD: begin
            card_clk <= '0;
            card_mosi <= cmd_or_response[$bits(cmd_or_response)-1];
            cmd_or_response <=
              {cmd_or_response[$bits(cmd_or_response)-2:0], 1'b1};
            bit_cnt <= bit_cnt - 1'b1;
            state <= SEND_CMD_CLK1;
          end

          SEND_CMD_CLK1: begin
            card_clk <= '1;
            state <= !bit_cnt ? SEND_CMD_NO_BITS : SEND_CMD;
          end

          SEND_CMD_NO_BITS: begin
            card_clk <= '0;
            card_mosi <= '1;
            bit_cnt <= 8;
            state <= WAIT_FOR_CMD_RESPONSE;
          end

          WAIT_FOR_CMD_RESPONSE: begin
            card_clk <= '1;
            cmd_or_response <=
              {cmd_or_response[$bits(cmd_or_response)-2:0], card_miso};
            bit_cnt <= bit_cnt - 1'b1;
            state <= WAIT_FOR_CMD_RESPONSE_CLK0;
          end

          WAIT_FOR_CMD_RESPONSE_CLK0: begin
            card_clk <= '0;
            if (bit_cnt) begin
              // Loop until 8 bits collected.
              state <= WAIT_FOR_CMD_RESPONSE;
            end else if (cmd_or_response[7]) begin
              // No response yet, get another 8 bits.
              bit_cnt <= 8;
              state <= WAIT_FOR_CMD_RESPONSE;
            end else begin
              /*
               * Additional bytes of response (if any)
               * are to be received separately.
               */
              state <= trailing_clocks_needed
                       ? SEND_TRAILING_CLOCKS
                       : return_state;
            end
          end

          RECEIVE_REST_OF_RESPONSE: begin
            card_clk <= '1;
            cmd_or_response <=
              {cmd_or_response[$bits(cmd_or_response)-2:0], card_miso};
            bit_cnt <= bit_cnt - 1'b1;
            state <= RECEIVE_REST_OF_RESPONSE_CLK0;
          end

          RECEIVE_REST_OF_RESPONSE_CLK0: begin
            card_clk <= '0;
            state <= bit_cnt
                     ? RECEIVE_REST_OF_RESPONSE
                     : (trailing_clocks_needed
                        ? SEND_TRAILING_CLOCKS
                        : return_state);
          end

          SEND_TRAILING_CLOCKS: begin
            /*
             * After every transaction, 8 clock cycles must be sent
             * to the card before the clocks can be stopped.
             */
            trailing_clocks_needed <= '0;
            card_clk <= '0;
            card_mosi <= '1;
            bit_cnt <= 4 * 8; // TBD!!!
            state <= SEND_TRAILING_CLOCKS1;
          end

          SEND_TRAILING_CLOCKS1: begin
            card_clk <= '1;
            bit_cnt <= bit_cnt - 1'b1;
            state <= SEND_TRAILING_CLOCKS0;
          end

          SEND_TRAILING_CLOCKS0: begin
            card_clk <= '0;
            state <= bit_cnt ? SEND_TRAILING_CLOCKS1 : return_state;
          end
        endcase
      end

      if (state == READY) begin
        if (rd)
          state <= READ_BLOCK;
      end else begin
        if (dout_ready & dout_valid)
          dout_valid <= '0;
      end
    end

endmodule

module SDCardAdapter
#(
  parameter BASE_ADDR
)
(
  input reset,
  input clk, // Up to 50 MHz

  output card_cs,
  output card_mosi,
  input card_miso,
  output card_clk,

  /*
   * addr=BASE_ADDR+0: r-o, status reg: bit1=rx byte ready, bit0=ready to start block/sector r/w
   * addr=BASE_ADDR+1: w-o, command reg: 0 - start block/sector read, 1 - start write
   * addr=BASE_ADDR+2: r/w, data reg
   * addr=BASE_ADDR+3: r-o, last I/O error
   * addr=BASE_ADDR+4 ...
   * addr=BASE_ADDR+5: r-o, capacity regs (32-bit: 16 + 16)
   * addr=BASE_ADDR+6 ...
   * addr=BASE_ADDR+7: r/w, address regs (32-bit: 16 + 16)
   */
  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we,

  output [5:0] debug_state // For troubleshooting: current state
);

  logic [31:0] lba;

  wire ready;
  wire [31:0] capacity;
  wire [15:0] error;

  wire [7:0] dout;
  wire rd, dout_valid, dout_ready;

  SDCard isdc
  (
    .reset(reset),
    .clk(clk),

    .card_cs(card_cs),
    .card_mosi(card_mosi),
    .card_miso(card_miso),
    .card_clk(card_clk),

    .ready(ready),
    .capacity(capacity),
    .address(lba),
    .error(error),

    .rd(rd),
    .dout(dout),
    .dout_valid(dout_valid),
    .dout_ready(dout_ready),

    .debug_state(debug_state)
  );

  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  assign rd = cs & we & (addr[7:0] == `SDCARD_REG_CMD) & (iodata == 'd0);
  assign dout_ready = cs & oe & (addr[7:0] == `SDCARD_REG_DATA);

  always_ff @(posedge clk or posedge reset)
    if (reset) begin
      lba <= '0;
    end else if (cs & we) begin
      case (addr[7:0])
        `SDCARD_REG_DATA: ; // TBD!!!
        `SDCARD_REG_ADDR15_0: lba[15:0] <= iodata;
        `SDCARD_REG_ADDR31_16: lba[31:16] <= iodata;
      endcase
    end

  logic [15:0] val;
  always_comb begin
    val = '0;
    case (addr[7:0])
      `SDCARD_REG_STATUS: val = { 14'b0, dout_valid, ready };
      `SDCARD_REG_DATA: val = { 8'b0, dout };
      `SDCARD_REG_ERROR: val = error;
      `SDCARD_REG_CAPACITY15_0: val = capacity[15:0];
      `SDCARD_REG_CAPACITY31_16: val = capacity[31:16];
      `SDCARD_REG_ADDR15_0: val = lba[15:0];
      `SDCARD_REG_ADDR31_16: val = lba[31:16];
    endcase
  end

  assign iodata = (cs & oe) ? val : {16{1'bz}};

endmodule
