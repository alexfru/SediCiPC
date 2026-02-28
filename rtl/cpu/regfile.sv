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
 * Register file.
 */

`include "asm.vh"

module RegFile
#(
  parameter WIDTH = 16
)
(
  input clk,
  input rst,

  input pc_ce,

  input [2:0] ri,
  input ri_we,

  input [2:0] rl,

  input [2:0] rr,
  input rr_bus_oe,
  input last_pc_bus_oe,

  input pc0,

  inout tri [WIDTH-1:0] data_bus,

  output [WIDTH-1:0] pc,
  output [WIDTH-1:0] rl_o,
  output [WIDTH-1:0] rr_o,

  output [WIDTH-1:0] dbg_r0, dbg_r1, dbg_r2, dbg_r3, dbg_r4, dbg_r5, dbg_sp
);

  logic [WIDTH-1:0] regs[0:7], last_pc;

  always_ff @(posedge clk or posedge rst)
    if (rst) begin
      regs[PC] <= '0;
      last_pc <= '0;
    end else if (ri_we)
      regs[ri] <= {data_bus[WIDTH-1:1], ((ri >= SP) ? 1'b0 : data_bus[0])};
    else if (pc_ce) begin
      last_pc <= regs[PC] | pc0; // last_pc is only used by the swi instruction
      regs[PC] <= regs[PC] + 2'b10;
    end

  assign pc = regs[PC];
  assign rl_o = regs[rl];
  assign rr_o = regs[rr];

  assign data_bus = last_pc_bus_oe
                    ? last_pc
                    : (rr_bus_oe ? regs[rr] : {WIDTH{1'bz}});

  assign dbg_r0 = regs[R0];
  assign dbg_r1 = regs[R1];
  assign dbg_r2 = regs[R2];
  assign dbg_r3 = regs[R3];
  assign dbg_r4 = regs[R4];
  assign dbg_r5 = regs[R5];
  assign dbg_sp = regs[SP];

endmodule
