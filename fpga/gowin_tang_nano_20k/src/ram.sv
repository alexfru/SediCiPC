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
 * RAM.
 */

`include "defs.vh"

/*
 * Attempt at a synchronous static RAM:
 * on one edge it samples the address and starts a read or write,
 * on the next edge it outputs the read data from that address.
 */
module Ram
#(
  parameter DATA_WIDTH = 16, // word width
            ADDR_WIDTH = 21, // byte address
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

  function [DATA_WIDTH-1:0] Extract
  (
    input [DATA_WIDTH/2-1:0] data_lo,
    input [DATA_WIDTH/2-1:0] data_hi,
    input wide,
    input a0
  );
    return wide ? {data_hi, data_lo}
                : (a0 ? {{(DATA_WIDTH/2){1'b0}}, data_hi}
                      : {{(DATA_WIDTH/2){1'b0}}, data_lo});
  endfunction

`ifdef UNDEFINED
  /*
   * Somehow, dual-port RAM inferred from this chunk of logic
   * ends up occupying twice as much physical RAM as it should.
   * Instead, we prefer to use "IP Core generated" RAM below.
   */
  logic [ADDR_WIDTH-1:0] addr_holder;
  logic [DATA_WIDTH-1:0] data_holder;
  logic wide_holder;
  localparam RAM_SIZE_IN_BYTES = RAM_SIZE_IN_KB*1024;
  logic [DATA_WIDTH/2-1:0] mem_lo[0:RAM_SIZE_IN_BYTES*8/DATA_WIDTH-1];
  logic [DATA_WIDTH/2-1:0] mem_hi[0:RAM_SIZE_IN_BYTES*8/DATA_WIDTH-1];
  localparam INNER_ADDR_WIDTH = $clog2($size(mem_lo)-1);

  logic [DATA_WIDTH-1:0] vdata_holder;

  always_ff @(posedge clk)
    if (cs) begin
      if (we) begin
        if (wide) begin
          mem_lo[addr[INNER_ADDR_WIDTH:1]] <= iodata[DATA_WIDTH/2-1:0];
          mem_hi[addr[INNER_ADDR_WIDTH:1]] <= iodata[DATA_WIDTH-1:DATA_WIDTH/2];
        end else if (addr[0])
          mem_hi[addr[INNER_ADDR_WIDTH:1]] <= iodata[DATA_WIDTH/2-1:0];
        else
          mem_lo[addr[INNER_ADDR_WIDTH:1]] <= iodata[DATA_WIDTH/2-1:0];
      end
      data_holder <= Extract(mem_lo[addr_holder[INNER_ADDR_WIDTH:1]],
                             mem_hi[addr_holder[INNER_ADDR_WIDTH:1]],
                             wide_holder,
                             addr_holder[0]);
      addr_holder <= addr;
      wide_holder <= wide;
    end

  assign iodata = (/*cs & */oe & !we) ? data_holder : {DATA_WIDTH{1'bz}};

  always_ff @(posedge pixel_clk)
    vdata_holder <= Extract(mem_lo[vaddr[INNER_ADDR_WIDTH:1]],
                            mem_hi[vaddr[INNER_ADDR_WIDTH:1]],
                            /*wide*/'1,
                            /*a0*/'0);

  assign vdata = vdata_holder;
`endif

`ifndef UNDEFINED
  /*
   * Somehow, dual-port RAM inferred from the above chunk of logic
   * ends up occupying twice as much physical RAM as it should.
   * Instead, we prefer to use "IP Core generated" RAM.
   */
  wire [7:0] dout_lo, dout_hi;
  logic [ADDR_WIDTH-1:0] vaddr_holder;

  localparam RAM_SIZE_IN_BYTES = RAM_SIZE_IN_KB*1024;
  localparam INNER_ADDR_WIDTH = $clog2(RAM_SIZE_IN_BYTES-1);
  if (RAM_SIZE_IN_KB == 16) begin
    Gowin_DPB_8KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_8KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else if (RAM_SIZE_IN_KB == 32) begin
    Gowin_DPB_16KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_16KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else if (RAM_SIZE_IN_KB == 48) begin
    Gowin_DPB_24KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_24KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else if (RAM_SIZE_IN_KB == 64) begin
    Gowin_DPB_32KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_32KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else if (RAM_SIZE_IN_KB == 80) begin
    Gowin_DPB_40KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_40KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else if (RAM_SIZE_IN_KB == 88) begin
    Gowin_DPB_44KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_44KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else if (RAM_SIZE_IN_KB == 92) begin
    Gowin_DPB_46KB mem_lo
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | !addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_lo),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH/2-1:0])
    );
    Gowin_DPB_46KB mem_hi
    (
      .clka(clk),
      .reseta(rst),
      .cea(cs),
      .ocea('1),
      .wrea(we & (wide | addr[0])),
      .ada(addr[INNER_ADDR_WIDTH-1:1]),
      .dina(wide
            ? iodata[DATA_WIDTH-1:DATA_WIDTH/2]
            : iodata[DATA_WIDTH/2-1:0]),
      .douta(dout_hi),

      .clkb(pixel_clk),
      .resetb(rst),
      .ceb('1),
      .oceb('1),
      .wreb('0),
      .adb(vaddr[INNER_ADDR_WIDTH-1:1]),
      .dinb('0),
      .doutb(vdata[DATA_WIDTH-1:DATA_WIDTH/2])
    );
  end else begin
    `ERROR("Unexpected RAM_SIZE_IN_KB");
  end

  logic [ADDR_WIDTH-1:0] addr_holder;
  logic wide_holder;

  always_ff @(posedge clk)
    if (cs) begin
      addr_holder <= addr;
      wide_holder <= wide;
    end

  wire [DATA_WIDTH-1:0] dout = Extract(dout_lo,
                                       dout_hi,
                                       wide_holder,
                                       addr_holder[0]);

  assign iodata = (/*cs & */oe & !we) ? dout : {DATA_WIDTH{1'bz}};

  always_ff @(posedge pixel_clk)
    vaddr_holder <= vaddr;
`endif

endmodule
