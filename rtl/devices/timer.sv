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
 * Basic periodic timer.
 */

module Timer
#(
  parameter BASE_ADDR,
            CLK_PREDIVIDER = 1
)
(
  input clk_bus,
  input clk_to_count,
  input rst,

  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we,

  output logic irq
);

  // TBD!!! Revisit clock domain crossing and possibly fix/improve this.
  logic [15:0] count_bus, count_meta, count_safe;
  logic [15:0] counter;
  localparam PREDIV_WIDTH = $clog2(CLK_PREDIVIDER);
  logic [PREDIV_WIDTH-1:0] prediv_cnt;

  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  always_ff @(posedge clk_bus or posedge rst)
    if (rst)
      count_bus <= '1;
    else if (cs && we && addr[7:0] == `TIMER_REG_COUNT)
      count_bus <= iodata;

  always_ff @(posedge clk_to_count or posedge rst)
    if (rst) begin
      count_meta <= '1;
      count_safe <= '1;
      counter <= '1;
      irq <= '0;
      prediv_cnt <= CLK_PREDIVIDER;
    end else begin
      count_meta <= count_bus;
      count_safe <= count_meta;

      if (prediv_cnt == 'd1) begin
        prediv_cnt <= CLK_PREDIVIDER;
        if (counter != 'd1) begin
          counter <= counter - 16'd1;
          irq <= '0;
        end else begin
          counter <= count_safe;
          irq <= '1;
        end
      end else begin
        prediv_cnt <= prediv_cnt - PREDIV_WIDTH'(1);
      end
    end

  assign iodata = (cs && oe && addr[7:0] == `TIMER_REG_COUNT)
                  ? count_bus
                  : {16{1'bz}};

endmodule
