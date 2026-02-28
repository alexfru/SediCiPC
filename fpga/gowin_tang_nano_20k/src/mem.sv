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
 * Memory (ROM + RAM).
 */

/*
 * Combined memory: synchronous ROM + synchronous RAM.
 * The ROM is in the lower half of the physical address space,
 * while the RAM is in the higher half.
 */
module Mem
#(
  parameter DATA_WIDTH = 16, // word width
            ADDR_WIDTH = 22, // byte address
            RAM_SIZE_IN_KB = 16
)
(
  /*
   * First port for normal memory reads and writes by the CPU.
   */
  input                   clk,
                          rst,
                          cs,
                          oe,
                          we,
                          wide,
         [ADDR_WIDTH-1:0] addr,

  inout  [DATA_WIDTH-1:0] iodata,

  /*
   * Second port for video memory reads.
   */
  input                   pixel_clk,
         [ADDR_WIDTH-1:0] vaddr,

  output [DATA_WIDTH-1:0] vdata
);

  logic rom_read_started,  ram_read_started;
  logic delayed_rom_read_started,  delayed_ram_read_started;
  logic [ADDR_WIDTH-1:0] addr_holder;

  wire is_ram_curr_addr = addr[ADDR_WIDTH-1];
  wire is_ram_held_addr = addr_holder[ADDR_WIDTH-1];

  always_ff @(posedge clk or posedge rst)
    if (rst) begin
      rom_read_started <= '0;
      ram_read_started <= '0;
      delayed_rom_read_started <= '0;
      delayed_ram_read_started <= '0;
    end else if (cs) begin
      delayed_rom_read_started <= rom_read_started;
      delayed_ram_read_started <= ram_read_started;
      rom_read_started <= we ? '0 : !is_ram_curr_addr;
      ram_read_started <= we ? '0 :  is_ram_curr_addr;
      if (!we)
        addr_holder <= addr; // hold read address
    end

  /*
   * Derive individual ROMs' and RAMs' cs, oe, we from 
   * aggregate memory's cs, oe, we based on the address
   * and the history of memory accesses.
   */
  wire rom_cs = cs & (!is_ram_curr_addr | rom_read_started);
  wire ram_cs = cs & ( is_ram_curr_addr | ram_read_started);
  wire ram_we = cs &  is_ram_curr_addr & we;
  wire rom_oe = oe & delayed_rom_read_started;
  wire ram_oe = oe & delayed_ram_read_started;

  // ROM
  Rom #(.ADDR_WIDTH(ADDR_WIDTH-1)) rom
  (
    .clk(clk),
    .rst(rst),
    .cs(rom_cs),
    .oe(rom_oe),
    .wide(wide),
    .addr(addr[ADDR_WIDTH-2:0]),
    .odata(iodata)
  );

  // RAM
  // N.B. if we is always 0, the RAM may be optimized out.
  Ram #(.ADDR_WIDTH(ADDR_WIDTH-1), .RAM_SIZE_IN_KB(RAM_SIZE_IN_KB)) ram
  (
    .clk(clk),
    .rst(rst),
    .cs(ram_cs),
    .oe(ram_oe),
    .we(ram_we),
    .wide(wide),
    .addr(addr[ADDR_WIDTH-2:0]),
    .iodata(iodata),

    .pixel_clk(pixel_clk),
    .vaddr(vaddr[ADDR_WIDTH-2:0]),
    .vdata(vdata)
  );

endmodule
