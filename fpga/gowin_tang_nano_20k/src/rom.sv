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
 * ROM.
 */

`include "regfile.vh"
`include "asm.vh"
`include "defs.vh"

/*
 * Attempt at a synchronous ROM with boot code:
 * on one edge it samples the address and starts a read,
 * on the next edge it outputs the data from that address.
 */
module Rom
#(
  parameter DATA_WIDTH = 16, // word width
            ADDR_WIDTH = 21  // byte address
)
(
  input                       clk,
                              rst,
                              cs,
                              oe,
                              wide,
             [ADDR_WIDTH-1:0] addr,

  output tri [DATA_WIDTH-1:0] odata
)/*synthesis syn_romstyle="logic"*/;
  /*
   * The special comment above makes the ROM synthesize as logic cells,
   * but this may result in unstable behavior with large ROMs (~8KB).
   */

  logic [ADDR_WIDTH-1:0] addr_holder;
  logic [DATA_WIDTH-1:0] data_holder;
  logic wide_holder;

  /*
   * N.B. with all memory values having the same width (ROM contains
   * 16-bit-long instructions), we can determine the number of
   * initializing values (instructions) and declare the memory size
   * as exactly that number automatically using this simple trick.
   */
`ifdef UNDEFINED
  wire [DATA_WIDTH-1:0] values [0:$bits({
    `define ROM_CODE
    `include "romtest.vh"
  })/DATA_WIDTH-1] = '{
    `include "romtest.vh"
    `undef ROM_CODE
  };
`else
  wire [DATA_WIDTH-1:0] values [0:$bits({
    `define ROM_CODE
    `include "uartboot.vh"
  })/DATA_WIDTH-1] = '{
    `include "uartboot.vh"
    `undef ROM_CODE
  };
`endif

  localparam INNER_ADDR_WIDTH = $clog2($size(values)-1);

  function [DATA_WIDTH-1:0] Extract
  (
    input [DATA_WIDTH-1:0] data,
    input wide,
    input a0
  );
    return wide
           ? data
           : (a0 ? {{(DATA_WIDTH/2){1'b0}}, data[DATA_WIDTH-1:DATA_WIDTH/2]}
                 : {{(DATA_WIDTH/2){1'b0}}, data[DATA_WIDTH/2-1:0]});
  endfunction

  always_ff @(posedge clk)
    if (cs) begin
      data_holder <= Extract(values[addr_holder[INNER_ADDR_WIDTH:1]],
                             wide_holder,
                             addr_holder[0]);
      addr_holder <= addr;
      wide_holder <= wide;
    end

  assign odata = (/*cs & */oe) ? data_holder : {DATA_WIDTH{1'bz}};

endmodule
