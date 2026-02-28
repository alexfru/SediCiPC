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
  SediCiPU2 crude assembler.

  How to compile as part of a test:
    gcc -std=c99 -O1 -Wall tst_XXX.c -o tst_XXX[.exe]

  tst_XXX[.exe] will output machine code to the tst_XXX.bin file
  and also produce tst_XXX's listing on the standard output.


  The machine code from tst_XXX.bin can be further converted into a
  UART-bootable hex file like so:

    bin2hex [-in tst_XXX.bin] <-out tst_XXX.hex> [-pa PA] [-ep EP]

  where PA is a 24-bit physical address in SediCi PC's memory
  and EP is a 24-bit entry point.

    PA of 0x200000 corresponds to the beginning of RAM.

    EP's 16 least significant bits provide CPU's PC register value.
    EP's 8 most significant bits provide the physical 16 KB memory
    block number containing the entry point (block 0x80 corresponds
    to the beginning of RAM).
    Bits 15-14 of PC tell which memory selector register (0 through 3)
    will hold said 16 KB block number.
*/

#ifndef JUST_OPS

#ifndef THIS_FILE
#error "THIS_FILE undefined"
#endif

#include <limits.h>
#include <string.h>
#include <stdlib.h>
#include <stdio.h>

#define STATIC_ASSERT(x) extern char StAtIcAsSeRt[(x) ? 1 : -1]

STATIC_ASSERT(CHAR_BIT == 8);

typedef unsigned short ushort;
typedef unsigned uint;
typedef unsigned long ulong;

enum
{
  r0, r1, r2, r3, r4, r5, sp, pc
};

#define CONCAT(A,B) CONCAT2(A,B)
#define CONCAT2(A,B) A ## B

#define RQ(V) (sizeof(char[(V) ? 1 : -1]) - 1) // yields 0, requires non-zero V else fails to compile

#define U(x) ((uint)(x))
#define MU1(x) (U(x) & 1U)
#define MU2(x) (U(x) & 3U)
#define MU3(x) (U(x) & 7U)
#define MU4(x) (U(x) & 0xFU)
#define MU6(x) (U(x) & 0x3FU)
#define MU7(x) (U(x) & 0x7FU)
#define MU8(x) (U(x) & 0xFFU)
#define MU9(x) (U(x) & 0x1FFU)
#define MUB(x) (U(x) & 0x7FFU)
#define MU(x) (U(x) & 0xFFFFU)
#define SXT6(imm)                (MU6(imm) - ((MU6(imm) & 0x20) << 1))
#define SXT7(imm)                (MU7(imm) - ((MU7(imm) & 0x40) << 1))
#define SXT8(imm)                (MU8(imm) - ((MU8(imm) & 0x80) << 1))
#define SXT9(imm)                (MU9(imm) - ((MU9(imm) & 0x100) << 1))
#define SXTB(imm)                (MUB(imm) - ((MUB(imm) & 0x400) << 1))
#define LESSSXT7(imm16)          (U(imm16) - SXT7(imm16))
#define HI9_FOR_LO_SIMM7(imm16)  (LESSSXT7(imm16) >> 7)
#define RQUIMM7(imm)             ((imm) + RQ(MU(imm) == MU7(imm)))
#define RQSIMM6(imm)             ((imm) + RQ(MU(imm) == MU(SXT6(imm))))
#define RQSIMM7(imm)             ((imm) + RQ(MU(imm) == MU(SXT7(imm))))
#define RQSIMM8(imm)             ((imm) + RQ(MU(imm) == MU(SXT8(imm))))
#define RQSIMM9(imm)             ((imm) + RQ(MU(imm) == MU(SXT9(imm))))
#define RQSIMMB(imm)             ((imm) + RQ(MU(imm) == MU(SXTB(imm))))

#define OP067(n0_6,rrr,RRR,imm7) ((MU3(n0_6)<<13) | (MU3(rrr)<<10) | (MU3(RRR)<<7) | MU7(imm7))
#define OP069(n0_6,rrr,imm9,L)   ((MU3(n0_6)<<13) | (MU3(rrr)<<10) | (MU9(imm9)<<1) | MU1(L))
#define OP06B(n0_6,rrr,imm11)    ((MU3(n0_6)<<13) | (MU3(rrr)<<10) | MUB(imm11))
#define OP7J(imm7,hh,cccc)       ((7U<<13) | (MU7(imm7)<<6) | (MU2(hh)<<4) | MU4(cccc))
#define OP7(rrr,RRR,O,hh,oooo)   ((7U<<13) | (MU3(rrr)<<10) | (MU3(RRR)<<7) | (MU1(O)<<6) | (MU2(hh)<<4) | MU4(oooo))

#define lb_(UN,rrr,RRR,simm7)      LINE(UN,OP067(0,rrr,RRR,RQSIMM7(simm7)) + RQ((rrr)<sp))
#define lb(rrr,RRR,simm7)          lb_(00,rrr,RRR,simm7)
#define lw_(UN,rrr,RRR,simm7)      LINE(UN,OP067(1,rrr,RRR,RQSIMM7(simm7)))
#define lw(rrr,RRR,simm7)          lw_(01,rrr,RRR,simm7)
#define andi_(UN,RRR,imm7)         LINE(UN,OP067(0,sp,RRR,RQUIMM7(imm7)) + RQ((RRR)<sp))
#define andi(RRR,imm7)             andi_(02,RRR,imm7)
#define ori_(UN,RRR,imm7)          LINE(UN,OP067(0,pc,RRR,RQUIMM7(imm7)) + RQ((RRR)<sp))
#define ori(RRR,imm7)              ori_(03,RRR,imm7)
#define sb_(UN,rrr,RRR,simm7)      LINE(UN,OP067(2,rrr,RRR,RQSIMM7(simm7)) + RQ((rrr)<sp) + RQ((rrr)!=(RRR)))
#define sb(rrr,RRR,simm7)          sb_(04,rrr,RRR,simm7)
#define sw_(UN,rrr,RRR,simm7)      LINE(UN,OP067(3,rrr,RRR,RQSIMM7(simm7)) + RQ((rrr)<pc) + RQ((rrr)!=(RRR)))
#define sw(rrr,RRR,simm7)          sw_(05,rrr,RRR,simm7)
#define xori_(UN,RRR,imm7)         LINE(UN,OP067(2,sp,RRR,RQUIMM7(imm7)) + RQ((RRR)<sp))
#define xori(RRR,imm7)             xori_(06,RRR,imm7)
#define cmpi__(RRR,simm7)          OP067(2,pc,RRR,RQSIMM7(simm7))
#define cmpi_(UN,RRR,simm7)        LINE(UN,cmpi__(RRR,simm7) + RQ((RRR)<sp))
#define cmpi(RRR,simm7)            cmpi_(07,RRR,simm7)
#define pushi_(UN,simm7)           LINE(UN,OP067(3,pc,7,RQSIMM7(simm7)))
#define pushi(simm7)               pushi_(10,simm7)
#define addi_(UN,rrr,RRR,simm7)    LINE(UN,OP067(4,rrr,RRR,RQSIMM7(simm7)) + RQ((rrr)<sp || (RRR)<pc) + RQ((rrr)<pc || (RRR)<sp))
#define addi(rrr,RRR,simm7)        addi_(11,rrr,RRR,simm7)
#define swi_(UN,simm6)             LINE(UN,OP067(4,sp,7,RQSIMM6(simm6)*2+1))
#define swi(simm6)                 swi_(12,simm6)
#define li_(UN,rrr,simm9)          LINE(UN,OP069(5,rrr,RQSIMM9(simm9),0) + RQ((rrr)<sp))
#define li(rrr,simm9)              li_(13,rrr,simm9)
#define last_(UN,imm7)             LINE(UN,OP067(5,sp,7,RQUIMM7(imm7)&~1U))
#define last(imm7)                 last_(14,imm7)
#define adcz_(UN,RRR)              LINE(UN,OP067(5,pc,RRR,-2) + RQ((RRR)<sp))
#define adcz(RRR)                  adcz_(15,RRR)
#define addu_(UN,rrr,imm9)         LINE(UN,OP069(5,rrr,imm9,1) + RQ((rrr)<pc))
#define addu(rrr,imm9)             addu_(16,rrr,imm9)
#define j_(UN,simm8)               LINE(UN,OP069(5,pc,MU8(RQSIMM8(simm8))*2,1))
#define j(simm8)                   j_(17,simm8)
#define jal_(UN,simm11)            LINE(UN,OP06B(6,sp,RQSIMMB(simm11)))
#define jal(simm11)                jal_(20,simm11)
#define lurpc_(UN,rrr,imm9)        LINE(UN,OP069(6,rrr,imm9,0) + RQ((rrr)<sp))
#define lurpc(rrr,imm9)            lurpc_(21,rrr,imm9)
#define asri_(UN,RRR,imm4)         LINE(UN,OP067(6,0,RRR,MU4(imm4)*2+1) + RQ((RRR)<sp) + RQ(MU4(imm4)))
#define asri(RRR,imm4)             asri_(22,RRR,imm4)
#define rli_(UN,RRR,imm4)          LINE(UN,OP067(6,1,RRR,MU4(imm4)*2+1) + RQ((RRR)<sp) + RQ(MU4(imm4)))
#define rli(RRR,imm4)              rli_(23,RRR,imm4)
#define sri_(UN,RRR,imm4)          LINE(UN,OP067(6,2,RRR,MU4(imm4)*2+1) + RQ((RRR)<sp) + RQ(MU4(imm4)))
#define sri(RRR,imm4)              sri_(24,RRR,imm4)
#define sli_(UN,RRR,imm4)          LINE(UN,OP067(6,3,RRR,MU4(imm4)*2+1) + RQ((RRR)<sp) + RQ(MU4(imm4)>=2))
#define sli(RRR,imm4)              sli_(25,RRR,imm4)
#define mf2_(UN)                   LINE(UN,OP069(6,4,-1,1))
#define mf2()                      mf2_(26)
#define m2f_(UN)                   LINE(UN,OP069(6,5,-1,1))
#define m2f()                      m2f_(27)
#define jc_(UN,simm7)              LINE(UN,OP7J(RQSIMM7(simm7),0,0))
#define jc(simm7)                  jc_(30,simm7)
#define jz_(UN,simm7)              LINE(UN,OP7J(RQSIMM7(simm7),0,1))
#define jz(simm7)                  jz_(31,simm7)
#define js_(UN,simm7)              LINE(UN,OP7J(RQSIMM7(simm7),0,2))
#define js(simm7)                  js_(32,simm7)
#define jleu_(UN,simm7)            LINE(UN,OP7J(RQSIMM7(simm7),0,3))
#define jleu(simm7)                jleu_(33,simm7)
#define jl_(UN,simm7)              LINE(UN,OP7J(RQSIMM7(simm7),0,4))
#define jl(simm7)                  jl_(34,simm7)
#define jle_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,5))
#define jle(simm7)                 jle_(35,simm7)
#define jo_(UN,simm7)              LINE(UN,OP7J(RQSIMM7(simm7),0,6))
#define jo(simm7)                  jo_(36,simm7)
#define jno_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,7))
#define jno(simm7)                 jno_(37,simm7)
#define jnc_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,8))
#define jnc(simm7)                 jnc_(38,simm7)
#define jnz_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,9))
#define jnz(simm7)                 jnz_(39,simm7)
#define jns_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,10))
#define jns(simm7)                 jns_(3A,simm7)
#define jgu_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,11))
#define jgu(simm7)                 jgu_(3B,simm7)
#define jge_(UN,simm7)             LINE(UN,OP7J(RQSIMM7(simm7),0,12))
#define jge(simm7)                 jge_(3C,simm7)
#define jg_(UN,simm7)              LINE(UN,OP7J(RQSIMM7(simm7),0,13))
#define jg(simm7)                  jg_(3D,simm7)
#define zxtb_(UN,rrr)              LINE(UN,OP7(rrr,7,0,0,14) + RQ((rrr)<sp))
#define zxtb(rrr)                  zxtb_(40,rrr)
#define sxtb_(UN,rrr)              LINE(UN,OP7(rrr,7,1,0,14) + RQ((rrr)<sp))
#define sxtb(rrr)                  sxtb_(41,rrr)
#define cpl_(UN,rrr)               LINE(UN,OP7(rrr,7,0,0,15) + RQ((rrr)<sp))
#define cpl(rrr)                   cpl_(42,rrr)
#define neg_(UN,rrr)               LINE(UN,OP7(rrr,7,1,0,15) + RQ((rrr)<sp))
#define neg(rrr)                   neg_(43,rrr)
#define sr_(UN,rrr,RRR)            LINE(UN,OP7(rrr,RRR,0,1,0) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define sr(rrr,RRR)                sr_(50,rrr,RRR)
#define sl_(UN,rrr,RRR)            LINE(UN,OP7(rrr,RRR,0,1,1) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define sl(rrr,RRR)                sl_(51,rrr,RRR)
#define rr_(UN,rrr,RRR)            LINE(UN,OP7(rrr,RRR,0,1,2) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define rr(rrr,RRR)                rr_(52,rrr,RRR)
#define rl_(UN,rrr,RRR)            LINE(UN,OP7(rrr,RRR,0,1,3) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define rl(rrr,RRR)                rl_(53,rrr,RRR)
#define asr_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,4) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define asr(rrr,RRR)               asr_(54,rrr,RRR)
#define xor_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,5) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define xor(rrr,RRR)               xor_(55,rrr,RRR)
#define and_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,6) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define and(rrr,RRR)               and_(56,rrr,RRR)
#define or_(UN,rrr,RRR)            LINE(UN,OP7(rrr,RRR,0,1,7) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define or(rrr,RRR)                or_(57,rrr,RRR)
#define adc_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,8) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define adc(rrr,RRR)               adc_(58,rrr,RRR)
#define sbb_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,9) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define sbb(rrr,RRR)               sbb_(59,rrr,RRR)
#define add_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,10) + RQ((rrr)<sp)/* + RQ((RRR)<sp)*/)
#define add(rrr,RRR)               add_(5A,rrr,RRR)
#define sub_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,11) + RQ((rrr)<sp)/* + RQ((RRR)<sp)*/)
#define sub(rrr,RRR)               sub_(5B,rrr,RRR)
#define cmp_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,12) + RQ((rrr)<sp)/* + RQ((RRR)<sp)*/)
#define cmp(rrr,RRR)               cmp_(5C,rrr,RRR)
#define mov_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,13) + RQ((rrr)<sp) + RQ((RRR)<pc))
#define mov(rrr,RRR)               mov_(5D,rrr,RRR)
#define msr_(UN,RRR,rrr)           LINE(UN,OP7(rrr,RRR,0,1,14) + RQ((rrr)<sp) + RQ((RRR)<sp) + RQ((rrr)!=(RRR)))
#define msr(RRR,rrr)               msr_(5E,RRR,rrr)
#define mrs_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,0,1,15) + RQ((rrr)<sp) + RQ((RRR)<sp) + RQ((rrr)!=(RRR)))
#define mrs(rrr,RRR)               mrs_(5F,rrr,RRR)
//#define sac16plus_(rrr,RRR,imm4)   LINE(UN,OP7(rrr,RRR,1,1,imm4) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define sac_(UN,rrr,RRR,imm4)      LINE(UN,OP7(rrr,RRR,0,2,imm4) + RQ((rrr)<sp) + RQ((RRR)<sp) + RQ(MU4(imm4)))
#define sac(rrr,RRR,imm4)          sac_(61,rrr,RRR,imm4)
#define reti_(UN)                  LINE(UN,OP7(7,7,0,2,0))
#define reti()                     reti_(62)
#define lbp_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,1,2,0) + RQ((rrr)<sp) + RQ((RRR)<sp))
#define lbp(rrr,RRR)               lbp_(70,rrr,RRR)
#define lwp_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,1,2,1) +                RQ((RRR)<sp))
#define lwp(rrr,RRR)               lwp_(71,rrr,RRR)
#define di_(UN)                    LINE(UN,OP7(7,7,1,2,2))
#define di()                       di_(72)
#define pop_(UN,rrr)               LINE(UN,OP7(rrr,7,1,2,3) + RQ((rrr)<sp))
#define pop(rrr)                   pop_(73,rrr)
#define sbp_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,1,2,4) + RQ((rrr)<sp) + RQ((RRR)<sp) + RQ((rrr)!=(RRR)))
#define sbp(rrr,RRR)               sbp_(80,rrr,RRR)
#define swp_(UN,rrr,RRR)           LINE(UN,OP7(rrr,RRR,1,2,5) + RQ((rrr)<pc) + RQ((RRR)<sp) + RQ((rrr)!=(RRR)))
#define swp(rrr,RRR)               swp_(81,rrr,RRR)
#define ei_(UN)                    LINE(UN,OP7(7,7,1,2,6))
#define ei()                       ei_(82)
#define push_(UN,rrr)              LINE(UN,OP7(rrr,7,1,2,7) + RQ((rrr)<sp))
#define push(rrr)                  push_(83,rrr)
#define add22adc33_(UN)            LINE(UN,OP7(7,7,1,2,8))
#define add22adc33()               add22adc33_(90)
#define cadd24_(UN)                LINE(UN,OP7(7,7,1,2,9))
#define cadd24()                   cadd24_(91)
#define cadd24adc3z_(UN)           LINE(UN,OP7(7,7,1,2,10))
#define cadd24adc3z()              cadd24adc3z_(92)
#define csub34_(UN)                LINE(UN,OP7(7,7,1,2,11))
#define csub34()                   csub34_(93)

#define stc_(UN)                   LINE(UN,cmpi__(pc,-1))
#define stc()                      stc_(A0)
#define nop_(UN)                   j_(UN,0)
#define nop()                      nop_(A1)
#define jlu_(UN,simm7)             jc_(UN,simm7)
#define jlu(simm7)                 jc(simm7)
#define je_(UN,simm7)              jz_(UN,simm7)
#define je(simm7)                  jz(simm7)
#define jgeu_(UN,simm7)            jnc_(UN,simm7)
#define jgeu(simm7)                jnc(simm7)
#define jne_(UN,simm7)             jnz_(UN,simm7)
#define jne(simm7)                 jnz(simm7)
#define clc_(UN)                   cmp_(UN,r0,r0)
#define clc()                      clc_(A2)

#define const16_(UN,a)             LINE(UN,a)
#define const16(a)                 const16_(B0,a)
#define const16x2(a,b)             const16_(B1,a), const16_(B2,b)
#define const16x3(a,b,c)           const16_(B3,a), const16_(B4,b), const16_(B5,c)
#define const16x4(a,b,c,d)         const16_(B6,a), const16_(B7,b), const16_(B8,c), const16_(B9,d)
#define const16x8(a,b,c,d,e,f,g,h) const16_(BA,a), const16_(BB,b), const16_(BC,c), const16_(BD,d), \
                                   const16_(BE,e), const16_(BF,f), const16_(C0,g), const16_(C1,h)
#define const8(a)                  const16_(C2, (a) % 256U)
#define const8x2(a,b)              const16_(C3, (a) % 256U + (b) * 256U)
#define const8x3(a,b,c)            const16_(C4, (a) % 256U + (b) * 256U), const16_(C5, (c) % 256U)
#define const8x4(a,b,c,d)          const16_(C6, (a) % 256U + (b) * 256U), const16_(C7, (c) % 256U + (d) * 256U)
#define const8x8(a,b,c,d,e,f,g,h)  const16_(C8, (a) % 256U + (b) * 256U), const16_(C9, (c) % 256U + (d) * 256U), \
                                   const16_(CA, (e) % 256U + (f) * 256U), const16_(CB, (g) % 256U + (h) * 256U)

#define li16_(UN,UN2,rrr,imm16)    li_(UN,rrr,MU7(imm16)), addu_(UN2,rrr,U(imm16)>>7)
#define li16(rrr,imm16)            li16_(D0,D1,rrr,imm16)
#define addi16_(UN,UN2,rrr,imm16)  addi_(UN,rrr,rrr,SXT7(imm16)), addu_(UN2,rrr,HI9_FOR_LO_SIMM7(imm16))
#define addi16(rrr,imm16)          addi16_(D2,D3,rrr,imm16)
#define pushi9(simm9)              li_(D4,r5,RQSIMM9(simm9)), push_(D5,r5)
#define pushi16(imm16)             li16_(D6,D7,r5,imm16), push_(D8,r5)
#define cmpi9(rrr,simm9)           li_(E0,r5,RQSIMM9(simm9)), cmp_(E1,rrr,r5)
#define cmpi16(rrr,imm16)          li16_(E2,E3,r5,imm16), cmp_(E4,rrr,r5)
#define andi9(rrr,simm9)           li_(E5,r5,RQSIMM9(simm9)), and_(E6,rrr,r5)
#define andi16(rrr,imm16)          li16_(E7,E8,r5,imm16), and_(E9,rrr,r5)
#define ori9(rrr,simm9)            li_(F0,r5,RQSIMM9(simm9)), or_(F1,rrr,r5)
#define ori16(rrr,imm16)           li16_(F2,F3,r5,imm16), or_(F4,rrr,r5)
#define xori9(rrr,simm9)           li_(F5,r5,RQSIMM9(simm9)), xor_(F6,rrr,r5)
#define xori16(rrr,imm16)          li16_(F7,F8,r5,imm16), xor_(F9,rrr,r5)
#define j_abs(addr16)              lw_(G0,pc,pc,0), const16_(G1,addr16)
#define jal_abs(addr16)            addi_(G2,r5,pc,4), lw_(G3,pc,pc,0), const16_(G4,addr16)
#define j15(simm15)                lurpc_(G5,r5,HI9_FOR_LO_SIMM7((U(simm15)+1)*2)), \
                                   addi_(G6,pc,r5,SXT7((U(simm15)+1)*2))
#define jal15(simm15)              lurpc_(G7,r5,HI9_FOR_LO_SIMM7((U(simm15)+1)*2)), \
                                   addi_(G8,pc,r5,SXT7((U(simm15)+1)*2+1))
#define larpc(rrr,simm6)           addi_(H0,rrr,pc,RQSIMM6(simm6)*2)
#define larpc15(rrr,simm15)        addi_(H1,rrr,pc,SXT7((U(simm15)+1)*2)), \
                                   addu_(H2,rrr,HI9_FOR_LO_SIMM7((U(simm15)+1)*2))

#define X_LABEL(X,NAME)            X(NAME - CONCAT(X, CONCAT(_, CONCAT(MODULE, CONCAT(_, CONCAT(NAME, CONCAT(_, __LINE__))))))), \
                                   label(CONCAT(X, CONCAT(_, CONCAT(MODULE, CONCAT(_, CONCAT(NAME, CONCAT(_, __LINE__)))))))
#define XR_LABEL(X,R,NAME)         X(R,NAME - CONCAT(X, CONCAT(_, CONCAT(MODULE, CONCAT(_, CONCAT(NAME, CONCAT(_, __LINE__))))))), \
                                   label(CONCAT(X, CONCAT(_, CONCAT(MODULE, CONCAT(_, CONCAT(NAME, CONCAT(_, __LINE__)))))))

#define j_label(name)              X_LABEL(j,name)
#define j15_label(name)            X_LABEL(j15,name)
#define jal_label(name)            X_LABEL(jal,name)
#define jal15_label(name)          X_LABEL(jal15,name)
#define larpc_label(rrr,name)      XR_LABEL(larpc,rrr,name)
#define larpc15_label(rrr,name)    XR_LABEL(larpc15,rrr,name)

#define JCC_LABEL(CC,NAME)         CONCAT(j, CC)(NAME - CONCAT(j, CONCAT(CC, CONCAT(_, CONCAT(MODULE, CONCAT(_, CONCAT(NAME, CONCAT(_, __LINE__)))))))), \
                                   label(CONCAT(j, CONCAT(CC, CONCAT(_, CONCAT(MODULE, CONCAT(_, CONCAT(NAME, CONCAT(_, __LINE__))))))))

#define jc_label(name)             JCC_LABEL(c,name)
#define jlu_label(name)            JCC_LABEL(lu,name)
#define jz_label(name)             JCC_LABEL(z,name)
#define je_label(name)             JCC_LABEL(e,name)
#define js_label(name)             JCC_LABEL(s,name)
#define jleu_label(name)           JCC_LABEL(leu,name)
#define jl_label(name)             JCC_LABEL(l,name)
#define jle_label(name)            JCC_LABEL(le,name)
#define jo_label(name)             JCC_LABEL(o,name)
#define jno_label(name)            JCC_LABEL(no,name)
#define jnc_label(name)            JCC_LABEL(nc,name)
#define jgeu_label(name)           JCC_LABEL(geu,name)
#define jnz_label(name)            JCC_LABEL(nz,name)
#define jne_label(name)            JCC_LABEL(ne,name)
#define jns_label(name)            JCC_LABEL(ns,name)
#define jgu_label(name)            JCC_LABEL(gu,name)
#define jge_label(name)            JCC_LABEL(ge,name)
#define jg_label(name)             JCC_LABEL(g,name)

#define JCC8_LABEL(CC,NAME)        CONCAT(j, CC)(1), j_label(NAME)

#define jc8_label(name)            JCC8_LABEL(nc,name)
#define jlu8_label(name)           JCC8_LABEL(nc,name)
#define jz8_label(name)            JCC8_LABEL(nz,name)
#define je8_label(name)            JCC8_LABEL(nz,name)
#define js8_label(name)            JCC8_LABEL(ns,name)
#define jleu8_label(name)          JCC8_LABEL(gu,name)
#define jl8_label(name)            JCC8_LABEL(ge,name)
#define jle8_label(name)           JCC8_LABEL(g,name)
#define jo8_label(name)            JCC8_LABEL(no,name)
#define jno8_label(name)           JCC8_LABEL(o,name)
#define jnc8_label(name)           JCC8_LABEL(c,name)
#define jgeu8_label(name)          JCC8_LABEL(c,name)
#define jnz8_label(name)           JCC8_LABEL(z,name)
#define jne8_label(name)           JCC8_LABEL(z,name)
#define jns8_label(name)           JCC8_LABEL(s,name)
#define jgu8_label(name)           JCC8_LABEL(leu,name)
#define jge8_label(name)           JCC8_LABEL(l,name)
#define jg8_label(name)            JCC8_LABEL(le,name)

#define JCC11_LABEL(CC,NAME)       CONCAT(j, CC)(1), jal_label(NAME)

#define jc11_label(name)           JCC11_LABEL(nc,name)
#define jlu11_label(name)          JCC11_LABEL(nc,name)
#define jz11_label(name)           JCC11_LABEL(nz,name)
#define je11_label(name)           JCC11_LABEL(nz,name)
#define js11_label(name)           JCC11_LABEL(ns,name)
#define jleu11_label(name)         JCC11_LABEL(gu,name)
#define jl11_label(name)           JCC11_LABEL(ge,name)
#define jle11_label(name)          JCC11_LABEL(g,name)
#define jo11_label(name)           JCC11_LABEL(no,name)
#define jno11_label(name)          JCC11_LABEL(o,name)
#define jnc11_label(name)          JCC11_LABEL(c,name)
#define jgeu11_label(name)         JCC11_LABEL(c,name)
#define jnz11_label(name)          JCC11_LABEL(z,name)
#define jne11_label(name)          JCC11_LABEL(z,name)
#define jns11_label(name)          JCC11_LABEL(s,name)
#define jgu11_label(name)          JCC11_LABEL(leu,name)
#define jge11_label(name)          JCC11_LABEL(l,name)
#define jg11_label(name)           JCC11_LABEL(le,name)

#define expect_c_(UN)              jnc_(UN,-1)
#define expect_c()                 expect_c_(I0)
#define expect_lu_(UN)             expect_c_(UN)
#define expect_lu()                expect_c()
#define expect_z_(UN)              jnz_(UN,-1)
#define expect_z()                 expect_z_(I1)
#define expect_e_(UN)              expect_z_(UN)
#define expect_e()                 expect_z()
#define expect_s_(UN)              jns_(UN,-1)
#define expect_s()                 expect_s_(I2)
#define expect_leu_(UN)            jgu_(UN,-1)
#define expect_leu()               expect_leu_(I3)
#define expect_l_(UN)              jge_(UN,-1)
#define expect_l()                 expect_l_(I4)
#define expect_le_(UN)             jg_(UN,-1)
#define expect_le()                expect_le_(I5)
#define expect_o_(UN)              jno_(UN,-1)
#define expect_o()                 expect_o_(I6)
#define expect_no_(UN)             jo_(UN,-1)
#define expect_no()                expect_no_(I7)
#define expect_ge_(UN)             jl_(UN,-1)
#define expect_ge()                expect_ge_(I8)
#define expect_g_(UN)              jle_(UN,-1)
#define expect_g()                 expect_g_(I9)
#define expect_nc_(UN)             jc_(UN,-1)
#define expect_nc()                expect_nc_(IA)
#define expect_geu_(UN)            expect_nc_(UN)
#define expect_geu()               expect_nc()
#define expect_nz_(UN)             jz_(UN,-1)
#define expect_nz()                expect_nz_(IB)
#define expect_ne_(UN)             expect_nz_(UN)
#define expect_ne()                expect_nz()
#define expect_ns_(UN)             js_(UN,-1)
#define expect_ns()                expect_ns_(IC)
#define expect_gu_(UN)             jleu_(UN,-1)
#define expect_gu()                expect_gu_(ID)

#define expect_r16(rrr,imm16)      addi16_(J0,J1,rrr,-U(imm16)), jnz_(J2,-1), li16_(J3,J4,rrr,imm16)

// TBD: remove these
#define addm_(UN,UN2,r,R,simm7)    lw_(UN,r5,R+RQ((R)<pc),simm7), add_(UN2,r+RQ((r)<r5)+RQ((R)!=(r)),r5)
#define addm(r,R,simm7)            addm_(Z0,Z1,r,R,simm7)
#define subm_(UN,UN2,r,R,simm7)    lw_(UN,r5,R+RQ((R)<pc),simm7), sub_(UN2,r+RQ((r)<r5)+RQ((R)!=(r)),r5)
#define subm(r,R,simm7)            subm_(Z2,Z3,r,R,simm7)
#define ls5r_(UN,UN2,r)            lw_(UN,r+RQ((r)<=r4),sp,2), lw_(UN2,r5,sp,0)
#define ls5r(r)                    ls5r_(Z4,Z5,r)
#define ss5r_(UN,UN2,r)            sw_(UN,r+RQ((r)<=r4),sp,2), sw_(UN2,r5,sp,0)
#define ss5r(r)                    ss5r_(Z6,Z7,r)

enum
{
// For each unlabelled instruction, create a uniquely named
// enumeration constant.
// Each instruction simply increments the "current" enumeration value.
// The unique name is constructed by concatenation with __LINE__.
// However, sometimes it's desired to have multiple instructions
// or constants on the same line, so to further differentiate
// between them and avoid enum redefinitions, the enumeration
// constant's name also includes another unique-ifying part,
// a constant that comes with every instruction. So, as long as
// the same instruction doesn't appear twice on the same line,
// (repeated instructions on the same line are rare) there should
// be no enum redefinitions from multiple instructions
// occupying the same line.
#define LINE(UN,X) LINE2(UN,MODULE,__LINE__)
#define LINE2(UN,MODULE,LINE) LINE3(UN,MODULE,LINE)
#define LINE3(UN,MODULE,LINE) CONCAT(BLAH, CONCAT(UN, CONCAT(_, CONCAT(MODULE, CONCAT(_, LINE)))))

// For each label, create an enumeration constant with a
// specified name.
#define label(NAME) NAME, CONCAT(UNDO_, NAME) = NAME - 1,
// If a trailing label is needed for the purpose of determining
// the code size, here's a special macro for that.
#define end_label(NAME) , NAME

#define JUST_OPS
#include THIS_FILE
#undef JUST_OPS

#undef LINE
#undef LINE2
#undef LINE3

#undef label
#undef end_label
};

const ushort mem[] =
{
#define LINE(UN,X) MU(X)

#define label(NAME)
#define end_label(NAME)

#define JUST_OPS
#include THIS_FILE
#undef JUST_OPS

#undef LINE

#undef label
#undef end_label
};

const ushort linenums[] =
{
#define LINE(UN,X) __LINE__

#define label(NAME)
#define end_label(NAME)

#define JUST_OPS
#include THIS_FILE
#undef JUST_OPS

#undef LINE

#undef label
#undef end_label
};

const char* const filenames[] =
{
#define LINE(UN,X) __FILE__

#define label(NAME)
#define end_label(NAME)

#define JUST_OPS
#include THIS_FILE
#undef JUST_OPS

#undef LINE

#undef label
#undef end_label
};

const char* post_slash(const char* s)
{
  const char* pslash = strrchr(s, '/');
  const char* pbackslash = strrchr(s, '\\');

  if (pslash && pbackslash)
    s = (pslash > pbackslash) ? pslash + 1 : pbackslash + 1;
  else if (pslash)
    s = pslash + 1;
  else if (pbackslash)
    s = pbackslash + 1;

  return s;
}

FILE* startup(int argc, char* argv[], char** outname, int* bigendian)
{
  FILE* f;

  if (argc < 2 || argc > 3)
  {
lusage:
    fprintf(stderr,
            "Usage:\n  %s [options] <output_file>\n"
            "Options:\n"
            "  -be   big-endian output\n",
            post_slash(argv[0]));
    exit(EXIT_FAILURE);
  }

  if ((*bigendian = !strcmp(argv[1], "-be")) != 0)
  {
    if (argc < 3)
      goto lusage;
    *outname = argv[2];
  }
  else
  {
    if (argc > 2)
      goto lusage;
    *outname = argv[1];
  }

  if ((f = fopen(*outname, "wb")) == NULL)
  {
    fprintf(stderr, "Can't create file \"%s\"\n", *outname);
    exit(EXIT_FAILURE);
  }

  return f;
}

void writebytes(FILE* f, char* outname, int bigendian, int nbytes, ulong value)
{
  int i;
  if (bigendian)
  {
    ulong tmp = 0;
    for (i = 0; i < nbytes; i++)
    {
      tmp = (tmp << 8) | (value & 0xFFU);
      value >>= 8;
    }
    value = tmp;
  }
  for (i = 0; i < nbytes; i++)
  {
    if (fputc(value & 0xFFU, f) == EOF)
    {
      fprintf(stderr, "Can't write to file \"%s\"\n", outname);
      exit(EXIT_FAILURE);
    }
    value >>= 8;
  }
}

int main(int argc, char* argv[])
{
  int bigendian = 0;
  char* outname = NULL;
  FILE* f = startup(argc, argv, &outname, &bigendian);
  uint size = sizeof(mem) / sizeof(mem[0]), idx, l = 1;
  const char* last_file = "";

  for (idx = 0; idx < size; idx++)
    writebytes(f, outname, bigendian, 2, mem[idx]);
  if (fclose(f))
  {
    fprintf(stderr, "Can't write to \"%s\"", outname);
    exit(EXIT_FAILURE);
  }

  f = NULL;

  for (idx = 0; idx < size; idx++)
  {
    int ch;

    if (strcmp(last_file, filenames[idx]))
    {
      if (f)
        fclose(f);
      if ((f = fopen(filenames[idx], "r")) == NULL)
      {
        fprintf(stderr, "Can't open %s\n", filenames[idx]);
        exit(EXIT_FAILURE);
      }

      last_file = filenames[idx];
      l = 1;
    }

    printf("%s:%-5u  %04X  %04X  ",
           filenames[idx],
           linenums[idx],
           idx * 2,
           mem[idx]);

    while (l < linenums[idx])
    {
      while ((ch = fgetc(f)) != '\n');
      l++;
    }
    if (l == linenums[idx])
    {
      while ((ch = fgetc(f)) != '\n')
        putchar(ch);
      l++;
    }

    putchar('\n');
  }

  fclose(f);

  return 0;
}

#endif // #endif of #ifndef JUST_OPS
