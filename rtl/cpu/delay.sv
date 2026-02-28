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
 * Delay line / minimal FIFO.
 */

`ifndef UNDEFINED

module Delay1
#(
  parameter WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output logic [WIDTH-1:0] out
);
  always_ff @(posedge clk)
    out <= in;
endmodule

module Delay2
#(
  parameter WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output logic [WIDTH-1:0] out
);
  logic [WIDTH-1:0] del1;
  always_ff @(posedge clk) begin
    del1 <= in;
    out <= del1;
  end
endmodule

module Delay4
#(
  parameter WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output logic [WIDTH-1:0] out
);
  logic [WIDTH-1:0] del1, del2, del3;
  always_ff @(posedge clk) begin
    del1 <= in;
    del2 <= del1;
    del3 <= del2;
    out <= del3;
  end
endmodule

`else

/*
 * TBD??? Somehow this implementation with two parameters
 * results in less stable video.
 */
module DelayInner
#(
  parameter DEPTH = 1,
            WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output [WIDTH-1:0] out
);

  logic [WIDTH-1:0] shift_reg[DEPTH-1:0];

  always_ff @(posedge clk) begin
    shift_reg[0] <= in;
    for (int i = 0; i < DEPTH - 1; i++)
      shift_reg[i + 1] <= shift_reg[i];
  end

  assign out = shift_reg[DEPTH-1];

endmodule

module Delay1
#(
  parameter WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output logic [WIDTH-1:0] out
);
  DelayInner #(.DEPTH(1), .WIDTH(WIDTH)) idi (.clk(clk), .in(in), .out(out));
endmodule

module Delay2
#(
  parameter WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output logic [WIDTH-1:0] out
);
  DelayInner #(.DEPTH(2), .WIDTH(WIDTH)) idi (.clk(clk), .in(in), .out(out));
endmodule

module Delay4
#(
  parameter WIDTH = 1
)
(
  input clk,
  input [WIDTH-1:0] in,
  output logic [WIDTH-1:0] out
);
  DelayInner #(.DEPTH(4), .WIDTH(WIDTH)) idi (.clk(clk), .in(in), .out(out));
endmodule

`endif
