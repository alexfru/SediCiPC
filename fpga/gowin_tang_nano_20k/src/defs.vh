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
 * Miscellaneous helper macros.
 */

`ifndef DEFS_VH
`define DEFS_VH

`define ERROR(x) wire dummy = ((0)'('b0))

/*
 * Macros to repeat a specified number of times
 * an item in a comma-separated list.
 */
`define REP1(x) x
`define REP2(x) `REP1(x),x
`define REP3(x) `REP2(x),x
`define REP4(x) `REP3(x),x
`define REP5(x) `REP4(x),x
`define REP6(x) `REP5(x),x
`define REP7(x) `REP6(x),x
`define REP8(x) `REP7(x),x
`define REP9(x) `REP8(x),x
`define REP10(x) `REP9(x),`REP1(x)
`define REP20(x) `REP10(x),`REP10(x)
`define REP30(x) `REP20(x),`REP10(x)
`define REP40(x) `REP30(x),`REP10(x)
`define REP50(x) `REP40(x),`REP10(x)
`define REP60(x) `REP50(x),`REP10(x)
`define REP70(x) `REP60(x),`REP10(x)
`define REP80(x) `REP70(x),`REP10(x)
`define REP90(x) `REP80(x),`REP10(x)
`define REP100(x) `REP90(x),`REP10(x)
`define REP200(x) `REP100(x),`REP100(x)
`define REP300(x) `REP200(x),`REP100(x)
`define REP400(x) `REP300(x),`REP100(x)
`define REP500(x) `REP400(x),`REP100(x)
`define REP600(x) `REP500(x),`REP100(x)
`define REP700(x) `REP600(x),`REP100(x)
`define REP800(x) `REP700(x),`REP100(x)
`define REP900(x) `REP800(x),`REP100(x)
`define REP1000(x) `REP900(x),`REP100(x)
`define REP2000(x) `REP1000(x),`REP1000(x)
`define REP3000(x) `REP2000(x),`REP1000(x)
`define REP4000(x) `REP3000(x),`REP1000(x)
`define REP5000(x) `REP4000(x),`REP1000(x)
`define REP6000(x) `REP5000(x),`REP1000(x)
`define REP7000(x) `REP6000(x),`REP1000(x)
`define REP8000(x) `REP7000(x),`REP1000(x)
`define REP9000(x) `REP8000(x),`REP1000(x)

`endif
