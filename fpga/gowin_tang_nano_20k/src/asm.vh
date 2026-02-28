/*
Copyright (c) 2024-2026, Alexey Frunze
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
  Crude assembler for the mini variant of SediCiPUv2.
  Used to encode instructions in ROM.
*/

`ifndef ASM_VH_
`define ASM_VH_

//`define RQ(V) ((V)/(V)-1) // yields 0, requires non-zero V else fails to compile
`define RQ(V) (((V)/(V))'('b0)) // yields 0, requires non-zero V else fails to compile

`define U(x) (16'(x))
`define MU1(x) (`U(x) & 16'h1)
`define MU2(x) (`U(x) & 16'h3)
`define MU3(x) (`U(x) & 16'h7)
`define MU4(x) (`U(x) & 16'hF)
`define MU7(x) (`U(x) & 16'h7F)
`define MU8(x) (`U(x) & 16'hFF)
`define MU9(x) (`U(x) & 16'h1FF)
`define MUB(x) (`U(x) & 16'h7FF)
`define SXT7(imm)                (`MU7(imm) - ((`MU7(imm)&16'h40)<<1))

`define OP067(n0_6,rrr,RRR,imm7) ((`MU3(n0_6)<<13) | (`MU3(rrr)<<10) | (`MU3(RRR)<<7) | `MU7(imm7))
`define OP069(n0_6,rrr,imm9,L)   ((`MU3(n0_6)<<13) | (`MU3(rrr)<<10) | (`MU9(imm9)<<1) | `MU1(L))
`define OP06B(n0_6,rrr,imm11)    ((`MU3(n0_6)<<13) | (`MU3(rrr)<<10) | `MUB(imm11))
`define OP7J(imm7,hh,cccc)       ((16'h7<<13) | (`MU7(imm7)<<6) | (`MU2(hh)<<4) | `MU4(cccc))
`define OP7(rrr,RRR,O,hh,oooo)   ((16'h7<<13) | (`MU3(rrr)<<10) | (`MU3(RRR)<<7) | (`MU1(O)<<6) | (`MU2(hh)<<4) | `MU4(oooo))

/*
 * N.B. minimum instruction set for CPU demonstration:
 *  li   r1, low(writable RAM addr) ; optional (r1 may be (X)OR'd in HW to point to such addr)
 *  addu r1, high(writable RAM addr) ; optional (ditto)
 *
 *  ori  r0, 0x7F   ; this helps show r0 change by lw; ALU instr
 *  lw   r0, [r1+0] ; mem load instr
 *  addi r0, r0, 1  ; this helps show storing and loading ever increasing value; ALU instr
 *  sw   r0, [r1+0] ; mem store instr
 *
 *  j    -5         ; optional (when at sw, pc may be made to wrap around to lw on increment); ALU instr
 */

/*
 * N.B. Strangely, an unused param is needed in parens
 * if there are no params at all. See e.g. nop().
 * Is this a GOWIN System Verilog bug?
 */

`define lb(rrr,RRR,simm7)      (`OP067(0,rrr,RRR,simm7) + `RQ((rrr)<SP))
`define lw(rrr,RRR,simm7)      (`OP067(1,rrr,RRR,simm7))
`define andi(RRR,imm7)         (`OP067(0,SP,RRR,imm7) + `RQ((RRR)<SP))
`define ori(RRR,imm7)          (`OP067(0,PC,RRR,imm7) + `RQ((RRR)<SP))
`define sb(rrr,RRR,simm7)      (`OP067(2,rrr,RRR,simm7) + `RQ((rrr)<SP) + `RQ((rrr)!=(RRR)))
`define sw(rrr,RRR,simm7)      (`OP067(3,rrr,RRR,simm7) + `RQ((rrr)<PC) + `RQ((rrr)!=(RRR)))
`define xori(RRR,imm7)         (`OP067(2,SP,RRR,imm7) + `RQ((RRR)<SP))
`define cmpi_(RRR,simm7)       (`OP067(2,PC,RRR,simm7))
`define cmpi(RRR,simm7)        (`cmpi_(RRR,simm7) + `RQ((RRR)<SP))
`define pushi(simm7)           (`OP067(3,PC,7,simm7))
`define addi(rrr,RRR,simm7)    (`OP067(4,rrr,RRR,simm7) + `RQ((rrr)<SP || (RRR)<PC) + `RQ((rrr)<PC || (RRR)<SP))
`define swi(simm6)             (`OP067(4,SP,7,(simm6)*2+1))
`define li(rrr,simm9)          (`OP069(5,rrr,simm9,0) + `RQ((rrr)<SP))
`define last(imm7)             (`OP067(5,SP,7,(imm7)&'b1111110))
`define adcz(RRR)              (`OP067(5,PC,RRR,-2) + `RQ((RRR)<SP))
`define addu(rrr,imm9)         (`OP069(5,rrr,imm9,1) + `RQ((rrr)<PC))
`define j(simm8)               (`OP069(5,PC,`MU8(simm8)*2,1))
`define jal(simm11)            (`OP06B(6,SP,simm11))
`define lurpc(rrr,imm9)        (`OP069(6,rrr,imm9,0) + `RQ((rrr)<SP))
`define asri(RRR,imm4)         (`OP067(6,0,RRR,`MU4(imm4)*2+1) + `RQ((RRR)<SP) + `RQ(`MU4(imm4)))
`define rli(RRR,imm4)          (`OP067(6,1,RRR,`MU4(imm4)*2+1) + `RQ((RRR)<SP) + `RQ(`MU4(imm4)))
`define sri(RRR,imm4)          (`OP067(6,2,RRR,`MU4(imm4)*2+1) + `RQ((RRR)<SP) + `RQ(`MU4(imm4)))
`define sli(RRR,imm4)          (`OP067(6,3,RRR,`MU4(imm4)*2+1) + `RQ((RRR)<SP) + `RQ(`MU4(imm4)>=2))
`define mf2(UNUSED)            (`OP069(6,4,-1,1))
`define m2f(UNUSED)            (`OP069(6,5,-1,1))
`define jc(simm7)              (`OP7J(simm7,0,0))
`define jz(simm7)              (`OP7J(simm7,0,1))
`define js(simm7)              (`OP7J(simm7,0,2))
`define jleu(simm7)            (`OP7J(simm7,0,3))
`define jl(simm7)              (`OP7J(simm7,0,4))
`define jle(simm7)             (`OP7J(simm7,0,5))
`define jo(simm7)              (`OP7J(simm7,0,6))
`define jno(simm7)             (`OP7J(simm7,0,7))
`define jnc(simm7)             (`OP7J(simm7,0,8))
`define jnz(simm7)             (`OP7J(simm7,0,9))
`define jns(simm7)             (`OP7J(simm7,0,10))
`define jgu(simm7)             (`OP7J(simm7,0,11))
`define jge(simm7)             (`OP7J(simm7,0,12))
`define jg(simm7)              (`OP7J(simm7,0,13))
`define zxtb(rrr)              (`OP7(rrr,7,0,0,14) + `RQ((rrr)<SP))
`define sxtb(rrr)              (`OP7(rrr,7,1,0,14) + `RQ((rrr)<SP))
`define cpl(rrr)               (`OP7(rrr,7,0,0,15) + `RQ((rrr)<SP))
`define neg(rrr)               (`OP7(rrr,7,1,0,15) + `RQ((rrr)<SP))
`define sr(rrr,RRR)            (`OP7(rrr,RRR,0,1,0) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define sl(rrr,RRR)            (`OP7(rrr,RRR,0,1,1) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define rr(rrr,RRR)            (`OP7(rrr,RRR,0,1,2) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define rl(rrr,RRR)            (`OP7(rrr,RRR,0,1,3) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define asr(rrr,RRR)           (`OP7(rrr,RRR,0,1,4) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define xor(rrr,RRR)           (`OP7(rrr,RRR,0,1,5) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define and(rrr,RRR)           (`OP7(rrr,RRR,0,1,6) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define or(rrr,RRR)            (`OP7(rrr,RRR,0,1,7) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define adc(rrr,RRR)           (`OP7(rrr,RRR,0,1,8) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define sbb(rrr,RRR)           (`OP7(rrr,RRR,0,1,9) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define add(rrr,RRR)           (`OP7(rrr,RRR,0,1,10) + `RQ((rrr)<SP)/* + `RQ((RRR)<SP)*/)
`define sub(rrr,RRR)           (`OP7(rrr,RRR,0,1,11) + `RQ((rrr)<SP)/* + `RQ((RRR)<SP)*/)
`define cmp(rrr,RRR)           (`OP7(rrr,RRR,0,1,12) + `RQ((rrr)<SP)/* + `RQ((RRR)<SP)*/)
`define mov(rrr,RRR)           (`OP7(rrr,RRR,0,1,13) + `RQ((rrr)<SP) + `RQ((RRR)<PC))
`define msr(RRR,rrr)           (`OP7(rrr,RRR,0,1,14) + `RQ((rrr)<SP) + `RQ((RRR)<SP) + `RQ((rrr)!=(RRR)))
`define mrs(rrr,RRR)           (`OP7(rrr,RRR,0,1,15) + `RQ((rrr)<SP) + `RQ((RRR)<SP) + `RQ((rrr)!=(RRR)))
//`define sac16plus(rrr,RRR,imm5) (`OP7(rrr,RRR,1,1,imm5) + `RQ((rrr)<SP) + `RQ((RRR)<SP) + `RQ(`MU5(imm5)>=16))
`define sac(rrr,RRR,imm4)      (`OP7(rrr,RRR,0,2,imm4) + `RQ((rrr)<SP) + `RQ((RRR)<SP) + `RQ(MU4(imm4)))
`define reti(UNUSED)           (`OP7(7,7,0,2,0))
`define lbp(rrr,RRR)           (`OP7(rrr,RRR,1,2,0) + `RQ((rrr)<SP) + `RQ((RRR)<SP))
`define lwp(rrr,RRR)           (`OP7(rrr,RRR,1,2,1) +                 `RQ((RRR)<SP))
`define di(UNUSED)             (`OP7(7,7,1,2,2))
`define pop(rrr)               (`OP7(rrr,7,1,2,3) + `RQ((rrr)<SP))
`define sbp(rrr,RRR)           (`OP7(rrr,RRR,1,2,4) + `RQ((rrr)<SP) + `RQ((RRR)<SP) + `RQ((rrr)!=(RRR)))
`define swp(rrr,RRR)           (`OP7(rrr,RRR,1,2,5) + `RQ((rrr)<PC) + `RQ((RRR)<SP) + `RQ((rrr)!=(RRR)))
`define ei(UNUSED)             (`OP7(7,7,1,2,6))
`define push(rrr)              (`OP7(rrr,7,1,2,7) + `RQ((rrr)<SP))
`define add22adc33(UNUSED)     (`OP7(7,7,1,2,8))
`define cadd24(UNUSED)         (`OP7(7,7,1,2,9))
`define cadd24adc3z(UNUSED)    (`OP7(7,7,1,2,10))
`define csub34(UNUSED)         (`OP7(7,7,1,2,11))

`define stc(UNUSED)            `cmpi_(PC,-1)
`define nop(UNUSED)            `j(0)
`define jlu(simm7)             `jc(simm7)
`define je(simm7)              `jz(simm7)
`define jgeu(simm7)            `jnc(simm7)
`define jne(simm7)             `jnz(simm7)
`define clc(UNUSED)            `cmp(R0,R0)
`define addm(r,R,simm7)        `lw(R5,R+`RQ((R)<PC),simm7), `add(r+`RQ((r)<R5)+`RQ((R)!=(r)),R5)
`define subm(r,R,simm7)        `lw(R5,R+`RQ((R)<PC),simm7), `sub(r+`RQ((r)<R5)+`RQ((R)!=(r)),R5)
`define ls5r(r)                `lw(r+`RQ((r)<=R4),SP,2), `lw(R5,SP,0)
`define ss5r(r)                `sw(r+`RQ((r)<=R4),SP,2), `sw(R5,SP,0)

`define const16(n)             `U(n)
`define chpair(p)              `U(`U(p)>>8)|(`U(p)<<8) // chpair("AZ") yields 0x5A41

`define li16(rrr,imm16)        `li(rrr,`MU7(imm16)), `addu(rrr,`U(imm16)>>7)
`define addi16(rrr,imm16)      `addi(rrr,rrr,`SXT7(imm16)), `addu(rrr,(`U(imm16)-`SXT7(imm16))>>7)
`define pushi16(imm16)         `li16(R5,imm16), `push(R5)
`define cmpi9(rrr,simm9)       `li(R5,simm9), `cmp(rrr,R5)
`define cmpi16(rrr,imm16)      `li16(R5,imm16), `cmp(rrr,R5)
`define j_abs(addr16)          `lw(PC,PC,0), `U(addr16)
`define jal_abs(addr16)        `addi(R5,PC,4), `j_abs(addr16)

`define expect_c(UNUSED)       `jnc(-1)
`define expect_lu(UNUSED)      `jgeu(-1)
`define expect_z(UNUSED)       `jnz(-1)
`define expect_e(UNUSED)       `jne(-1)
`define expect_s(UNUSED)       `jns(-1)
`define expect_leu(UNUSED)     `jgu(-1)
`define expect_l(UNUSED)       `jge(-1)
`define expect_le(UNUSED)      `jg(-1)
`define expect_o(UNUSED)       `jno(-1)
`define expect_no(UNUSED)      `jo(-1)
`define expect_ge(UNUSED)      `jl(-1)
`define expect_g(UNUSED)       `jle(-1)
`define expect_nc(UNUSED)      `jc(-1)
`define expect_geu(UNUSED)     `jlu(-1)
`define expect_nz(UNUSED)      `jz(-1)
`define expect_ne(UNUSED)      `je(-1)
`define expect_ns(UNUSED)      `js(-1)
`define expect_gu(UNUSED)      `jleu(-1)

`define expect_r16(rrr,imm16)  `addi16(rrr,-`U(imm16)), `jnz(-1), `li16(rrr,imm16)

`endif
