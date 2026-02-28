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
 * System information available to software.
 */

`include "hwregs.vh"

module SysInfo
#(
  parameter BASE_ADDR,
            RAM_SIZE_IN_KB
)
(
  input clk,
  input rst,

  /*
   * addr=BASE_ADDR+0: r, CPU Ver reg
   * addr=BASE_ADDR+1: r, HW Ver reg
   * addr=BASE_ADDR+2: r, RAM Size reg
   */
  input [15:0] addr,
  inout [15:0] iodata,
  input oe,
  input we
);

  wire cs = (addr[15:8] == BASE_ADDR[15:8]);

  logic [15:0] val;
  always_comb begin
    val = '0;
    case (addr[7:0])
      `SYSINFO_REG_CPU_VER: val = '0;
      `SYSINFO_REG_HW_VER: val = '0;
      `SYSINFO_REG_RAM_SIZE: val = RAM_SIZE_IN_KB;
    endcase
  end

  assign iodata = (cs & oe) ? val : {16{1'bz}};

endmodule
