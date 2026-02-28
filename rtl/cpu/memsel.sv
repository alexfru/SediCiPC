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
 * SediCiPUv2 CPU, mini variant.
 *
 * Memory selector registers of the CPU.
 */

module MemSelRegs
#(
  parameter REG_CNT = 8,
            WIDTH = 8,
            BASE_ADDR
)
(
  input clk,
  input rst,

  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we,

  input [$clog2(REG_CNT)-1:0] sel,
  output [WIDTH-1:0] block
);

  localparam IDX_WIDTH = $clog2(REG_CNT);

  logic [WIDTH-1:0] regs [0:REG_CNT-1];
  wire cs = (addr[15:8] == BASE_ADDR[15:8]) && (addr[7:0] < REG_CNT);

  always_ff @(posedge clk or posedge rst)
    if (rst) begin
      /*
       * First memory selectors of both the program/code space and data space
       * should point to memory block 0 upon reset.
       */
      regs[0] <= '0;
      regs[REG_CNT / 2] <= '0;
    end else if (cs && we)
      regs[addr[IDX_WIDTH-1:0]] <= iodata[WIDTH-1:0];

  assign iodata = (cs && oe) ? 16'(regs[addr[IDX_WIDTH-1:0]]) : {16{1'bz}};

  assign block = regs[sel];

endmodule
