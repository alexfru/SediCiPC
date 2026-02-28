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
 * Instruction decoder / control unit.
 */

`include "alu.vh"
`include "immdecoder.vh"
`include "regfile.vh"

module InstrDecoder
#(
  parameter WIDTH = 16
)
(
  input [STAGE_CNT-1:0] stage_mask,
  input [WIDTH-1:0] instr,

  output logic is_mem,
  output logic is_mem_store,
  output logic mem_word_width,
  output logic mem_pc_space,

  output logic [3:0] alu_op,
  output logic alu_oe,

  output logic [2:0] ri,
  output logic ri_we,

  output logic [2:0] rl,
  output logic [1:0] rl_sel,

  output logic [2:0] imm_sel,
  output logic [2:0] rr,
  output logic rr_sel,
  output logic rr_bus_oe,
  output logic last_pc_bus_oe,

  output logic flags_sel_input_databus,
  output logic flags_we,
  output logic flags_oe,

  output logic addr_sel,

  output logic int_enable_sel0,
  output logic int_enable_we,

  output logic sys_reg_oe,
  output logic sys_reg_we,

  output logic reset_on_instr_end
);

  logic [2:0] rrr, RRR;

  always_comb begin
    rrr = instr[12:10];
    RRR = instr[9:7];

    is_mem = '0;
    is_mem_store = '0;
    mem_word_width = '0;
    mem_pc_space = '0;

    alu_op = ALU_ADD;
    alu_oe = '0;

    ri = '0;
    ri_we = '0;

    rl = '0;
    rl_sel = ALU_LEFT_FILE_REG;

    imm_sel = IMM_NEG1;
    rr = '0;
    rr_sel = ALU_RIGHT_IMM;
    rr_bus_oe = '0;
    last_pc_bus_oe = '0;

    flags_sel_input_databus = '0;
    flags_we = '0;
    flags_oe = '0;

    addr_sel = ADDR_ALU;

    int_enable_sel0 = '0;
    int_enable_we = '0;

    sys_reg_oe = '0;
    sys_reg_we = '0;

    reset_on_instr_end = stage_mask[STAGE_EX];

    // N.B. if there are multiple matches, the first takes precedence.
    casex (instr)
    'b000110XXXxxxxxxx:  //  and            RRR, imm7          ; when lb, rrr==sp
    begin
      alu_op = ALU_AND;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_UINT7;
    end
    'b000111XXXxxxxxxx:  //  or             RRR, imm7          ; when lb, rrr==pc
    begin
      alu_op = ALU_OR;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_UINT7;
    end
    'b00XxxxXXXxxxxxxx:  //lb/lw/lh         rrr, (RRR + simm7) ; rrr!=sp,pc when lb (N.B. lh is 32-bit ISA only)
    begin
      /*
       * During STAGE_EX:
       *   RRR + simm7
       *   start reading mem[RRR + simm7]
       * During STAGE_MEM:
       *   read mem[RRR + simm7]
       * During STAGE_WB:
       *   rrr <= mem[RRR + simm7]
       */
      is_mem = '1;
      is_mem_store = '0;
      mem_word_width = instr[13];
      mem_pc_space = (RRR == PC);

      alu_op = ALU_ADD;

      ri = rrr;
      ri_we = stage_mask[STAGE_WB];

      rl = RRR;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_SINT7;

      reset_on_instr_end = stage_mask[STAGE_WB];
    end

    'b010110XXXxxxxxxx:  //  xor            RRR, imm7           ; when sb, rrr==sp
    begin
      alu_op = ALU_XOR;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_UINT7;
    end
    'b010111XXXxxxxxxx:  //  cmp            RRR, simm7 ; stc    ; when sb, rrr==pc
    begin
      alu_op = ALU_SUB;
      alu_oe = stage_mask[STAGE_EX];

      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_SINT7;
    end
    'b011111???xxxxxxx:  //  push           simm7               ; when sw, rrr==pc
    begin
      /*
       * During STAGE_FETCH1:
       *   DelayReg <= sp + (-2)
       * During STAGE_EX:
       *   0 + simm7
       *   start writing simm7 to mem[DelayReg]
       * During STAGE_MEM:
       *   write simm7 to mem[]
       *   sp <= sp + (-2)
       */
      is_mem = '1;
      is_mem_store = '1;
      mem_word_width = '1;

      alu_op = ALU_ADD;
      alu_oe = |stage_mask[STAGE_MEM:STAGE_EX];

      ri = SP;
      ri_we = stage_mask[STAGE_MEM];

      rl = SP;
      rl_sel = stage_mask[STAGE_EX] ? ALU_LEFT_ZERO : ALU_LEFT_FILE_REG;

      imm_sel = stage_mask[STAGE_EX] ? IMM_SINT7 : IMM_NEG2;
      rr_sel = ALU_RIGHT_IMM;

      addr_sel = ADDR_DELAY_REG;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b01XxxxXXXxxxxxxx:  //sb/sw/sh         rrr, (RRR + simm7)  ; rrr!=sp,pc when sb ; rrr!=pc when sw (N.B. sh is 32-bit ISA only)
    begin
      /*
       * During STAGE_EX:
       *   RRR + simm7
       *   start writing rrr to mem[RRR + simm7]
       * During STAGE_MEM:
       *   write rrr to mem[RRR + simm7]
       */
      is_mem = '1;
      is_mem_store = '1;
      mem_word_width = instr[13];
      mem_pc_space = (RRR == PC);

      alu_op = ALU_ADD;

      rl = RRR;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_SINT7;
      rr = rrr;
      rr_bus_oe = stage_mask[STAGE_EX];

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end

    'b100110???xxxxxx1:  //  swi            simm6*2         ; when rrr==sp, odd-valued simm7 ; invokes ISR at (simm7&(-2)), disabling interrupts
    begin
      /*
       * During STAGE_EX:
       *   sp + (-2)
       *   start writing pre-incremented pc (last_pc in RegFile)
       *     to mem[sp + (-2)]
       * During STAGE_MEM:
       *   write pre-incremented pc to mem[sp + (-2)]
       * During STAGE_WB:
       *   pc <= 0 + simm7
       *   interrupt enable flag <= 0
       */
      is_mem = '1;
      is_mem_store = '1;
      mem_word_width = '1;

      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_WB];

      ri = PC;
      ri_we = stage_mask[STAGE_WB];

      rl = stage_mask[STAGE_EX] ? SP : PC;
      rl_sel = stage_mask[STAGE_WB] ? ALU_LEFT_ZERO : ALU_LEFT_FILE_REG;

      imm_sel = stage_mask[STAGE_WB] ? IMM_SINT7 : IMM_NEG2;
      rr_sel = ALU_RIGHT_IMM;

      /*
       * Mix the interrupt enable flag into the LSB of PC being stored in
       * memory. This is done in RegFile's internal last_pc register.
       */
      last_pc_bus_oe = stage_mask[STAGE_EX];

      // Clear the interrupt enable flag.
      int_enable_sel0 = stage_mask[STAGE_WB];
      int_enable_we = stage_mask[STAGE_WB];

      reset_on_instr_end = stage_mask[STAGE_WB];
    end
    'b100111XXXxxxxxx1:  //add              rrr, RRR, simm7 ; sl ; except {sp,pc,imm},{pc,sp,imm},{pc,pc,imm} ; `add pc, RRR, simm7` preserves flags (ditto `sp,RRR,simm7`)
    begin
      /*
       * Special case with linking: add pc, RRR, odd-valued simm7.
       *
       * During STAGE_EX:
       *   r5 <= pc
       *   DelayReg <= RRR + simm7
       * During STAGE_MEM:
       *   pc <= DelayReg & -1
       */
      alu_op = stage_mask[STAGE_EX] ? ALU_ADD : ALU_AND;
      alu_oe = stage_mask[STAGE_MEM];

      ri = stage_mask[STAGE_EX] ? R5 : PC;
      ri_we = |stage_mask[STAGE_MEM:STAGE_EX];

      rl = RRR;
      rl_sel = stage_mask[STAGE_EX] ? ALU_LEFT_FILE_REG : ALU_LEFT_DELAY_REG;

      rr = PC;
      rr_bus_oe = stage_mask[STAGE_EX];
      imm_sel = stage_mask[STAGE_EX] ? IMM_SINT7 : IMM_NEG1;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b100xxxXXXxxxxxxx:  //add              rrr, RRR, simm7 ; sl ; except {sp,pc,imm},{pc,sp,imm},{pc,pc,imm} ; `add pc, RRR, simm7` preserves flags (ditto `sp,RRR,simm7`)
    begin
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX] & (rrr < SP);

      rl = RRR;

      imm_sel = IMM_SINT7;
    end

    'b101110???xxxxxx0:  //  last           imm6*2              ; when rrr==sp
    begin
      /*
       * During STAGE_EX:
       *   sp <= sp + imm7
       * During STAGE_MEM:
       *   pc <= r5
       */
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = stage_mask[STAGE_EX] ? SP : PC;
      ri_we = |stage_mask[STAGE_MEM:STAGE_EX];

      rl = SP;

      rr = R5;
      rr_bus_oe = stage_mask[STAGE_MEM];
      imm_sel = IMM_UINT7;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b101111XXX??????0:  //  adcz           RRR                 ; when rrr==pc
    begin
      alu_op = ALU_ADC;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl_sel = ALU_LEFT_ZERO; // Add RRR to 0.

      rr = RRR;
      rr_sel = ALU_RIGHT_FILE_REG;
    end
    'b101xxxXXXXXXXXX0:  //li               rrr, simm9          ; when rrr!=sp,pc ; rrr = simm9
    begin
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl_sel = ALU_LEFT_ZERO; // Add imm to 0.

      imm_sel = IMM_SINT9;
    end

    'b101111XXXXXXXX?1:  //  j              simm8*2             ; when rrr==pc
    begin
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr; // rrr==PC
      ri_we = stage_mask[STAGE_EX];

      rl = rrr; // rrr==PC

      imm_sel = IMM_SINT9;
    end
    'b101xxxXXXXXXXXX1:  //addu             rrr, simm9          ; when rrr!=pc ; rrr += simm9 << 7 ; `addu sp, simm9` preserves flags
    begin
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX] & (rrr < SP);

      rl = rrr;

      imm_sel = IMM_UPPER_SINT9;
    end

    // N.B. to avoid order ambiguity, specify LSB of instr/imm for jal.
    'b11011XXXXXXXXXX0,
    'b11011XXXXXXXXXX1:  //jal              simm11*2  ; when rrr==sp,pc
    begin
      /*
       * During STAGE_EX:
       *   r5 <= pc
       *   DelayReg <= pc + simm11 * 2
       * During STAGE_MEM:
       *   pc <= DelayReg & -1
       */
      alu_op = stage_mask[STAGE_EX] ? ALU_ADD : ALU_AND;
      alu_oe = stage_mask[STAGE_MEM];

      ri = stage_mask[STAGE_EX] ? R5 : PC;
      ri_we = |stage_mask[STAGE_MEM:STAGE_EX];

      rl = PC;
      rl_sel = stage_mask[STAGE_EX] ? ALU_LEFT_FILE_REG : ALU_LEFT_DELAY_REG;

      rr = PC;
      rr_bus_oe = stage_mask[STAGE_EX];
      imm_sel = stage_mask[STAGE_EX] ? IMM_DBL_SINT11 : IMM_NEG1;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b110xxxXXXXXXXXX0:  //  lurpc          rrr, simm9 ; when rrr!=sp,pc ; rrr = pc + (simm9 << 7)
    begin
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl = PC;

      imm_sel = IMM_UPPER_SINT9;
    end
    'b110000XXX?xxxxx1:  //asr              RRR, imm5 ; when rrr==0 (imm5 <= 15 in 16-bit ISA)
    begin
      alu_op = ALU_ASR;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_SINT9;
    end
    'b110001XXX?xxxxx1:  //rl               RRR, imm5 ; when rrr==1 (imm5 <= 15 in 16-bit ISA)
    begin
      alu_op = ALU_RL;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_SINT9;
    end
    'b110010XXX?xxxxx1:  //sr               RRR, imm5 ; when rrr==2 (imm5 <= 15 in 16-bit ISA)
    begin
      alu_op = ALU_SR;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_SINT9;
    end
    'b110011XXX?xxxxx1:  //sl               RRR, imm5 ; when rrr==3 (imm5 <= 15 in 16-bit ISA)
    begin
      alu_op = ALU_SL;
      alu_oe = stage_mask[STAGE_EX];

      ri = RRR;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_SINT9;
    end
    'b110100?????????1:  //  mf2                      ; when rrr==4
    begin
      flags_sel_input_databus = '1;
      flags_we = stage_mask[STAGE_EX];

      rr = R2;
      rr_bus_oe = stage_mask[STAGE_EX];
    end
    'b110101?????????1:  //  m2f                      ; when rrr==5
    begin
      ri = R2;
      ri_we = stage_mask[STAGE_EX];

      flags_oe = stage_mask[STAGE_EX];
    end

    'b111xxx???0001110:  //zxtb             rrr
    begin
      alu_op = ALU_ZXTB;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl = rrr;
    end
    'b111xxx???1001110:  //sxtb             rrr
    begin
      alu_op = ALU_SXTB;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl = rrr;
    end
    'b111xxx???0001111:  //cpl              rrr
    begin
      alu_op = ALU_XOR;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl = rrr;

      imm_sel = IMM_NEG1;
    end
    'b111xxx???1001111:  //neg              rrr
    begin
      alu_op = ALU_SUB;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl_sel = ALU_LEFT_ZERO; // Subtract rrr from 0.

      rr = rrr;
      rr_sel = ALU_RIGHT_FILE_REG;
    end
    'b111xxxxxxx00xxxx:  // j<cond0-13>      simm7*2
    begin
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = PC;
      ri_we = stage_mask[STAGE_EX];

      rl = PC;

      imm_sel = IMM_COND;
    end

    'b111xxxXXX0011110:  //msr              RRR, rrr ; set RRR-reg-indexed selector from reg rrr
    begin
      // SysReg[RRR & -1] <= rrr
      alu_op = ALU_AND;

      rl = RRR;

      rr = rrr;
      imm_sel = IMM_NEG1;
      rr_sel = ALU_RIGHT_IMM;
      rr_bus_oe = stage_mask[STAGE_EX];

      sys_reg_we = stage_mask[STAGE_EX];
    end
    'b111xxxXXX0011111:  //mrs              rrr, RRR ; get RRR-reg-indexed selector to reg rrr
    begin
      // rrr <= SysReg[RRR & -1]
      alu_op = ALU_AND;

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl = RRR;

      imm_sel = IMM_NEG1;
      rr_sel = ALU_RIGHT_IMM;

      sys_reg_oe = stage_mask[STAGE_EX];
    end
    'b111xxxXXX0011100:  //ALU<op12>=cmp    rrr, RRR
    begin
      alu_op = ALU_SUB;

      flags_we = stage_mask[STAGE_EX];

      rl = rrr;

      rr = RRR;
      rr_sel = ALU_RIGHT_FILE_REG;
    end
    'b111xxxXXX0011101:  //ALU<op13>=mov    rrr, RRR
    begin
      alu_op = ALU_OR;
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];

      rl = RRR;

      rr = RRR;
      rr_sel = ALU_RIGHT_FILE_REG;
    end
    'b111xxxXXX001xxxx:  //ALU<op0-11>      rrr, RRR
    begin
      case (instr[3:0])
        'b0000: alu_op = ALU_SR;
        'b0001: alu_op = ALU_SL;
        'b0010: alu_op = ALU_RR;
        'b0011: alu_op = ALU_RL;
        'b0100: alu_op = ALU_ASR;
        'b0101: alu_op = ALU_XOR;
        'b0110: alu_op = ALU_AND;
        'b0111: alu_op = ALU_OR;
        'b1000: alu_op = ALU_ADC;
        'b1001: alu_op = ALU_SBB;
        'b1010: alu_op = ALU_ADD;
        'b1011: alu_op = ALU_SUB;
      endcase
      alu_oe = stage_mask[STAGE_EX];

      ri = rrr;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = rrr;

      rr = RRR;
      rr_sel = ALU_RIGHT_FILE_REG;
    end

//  'b111xxxXXX101xxxx:  //sac              rrr, RRR, 16 + imm4 (32-bit ISA only)
    'b111??????0100000:  //  reti                          ; when imm4==0 ; returns from ISR, restoring interrupt enable/disable
    begin
      /*
       * During STAGE_EX:
       *   start reading mem[sp + (-2)]
       * During STAGE_MEM:
       *   read mem[sp + (-2)]
       * During STAGE_WB:
       *   pc <= mem[sp + (-2)]
       *   interrupt enable flag <= LSB of mem[sp + (-2)]
       */
      is_mem = '1;
      mem_word_width = '1;

      alu_op = ALU_ADD;

      ri = PC;
      ri_we = stage_mask[STAGE_WB];

      rl = SP;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_NEG2;

      /*
       * Set the interrupt enable flag from the LSB of PC being loaded
       * from memory.
       */
      int_enable_sel0 = '0;
      int_enable_we = stage_mask[STAGE_WB];

      reset_on_instr_end = stage_mask[STAGE_WB];
    end
    'b111xxxXXX010xxxx:  //sac              rrr, RRR, imm4 ; when imm4!=0
    begin
      /*
       * During STAGE_EX:
       *   DelayReg <= RRR << imm4
       * During STAGE_MEM:
       *   rrr <= rrr + DelayReg
       */
      alu_op = stage_mask[STAGE_EX] ? ALU_SL : ALU_ADD;
      alu_oe = stage_mask[STAGE_MEM];

      ri = rrr;
      ri_we = stage_mask[STAGE_MEM];
      flags_we = stage_mask[STAGE_MEM];

      rl = RRR;
      rl_sel = stage_mask[STAGE_EX] ? ALU_LEFT_FILE_REG : ALU_LEFT_DELAY_REG;

      rr = rrr;
      rr_sel = stage_mask[STAGE_EX] ? ALU_RIGHT_IMM : ALU_RIGHT_FILE_REG;
      imm_sel = IMM_UINT7;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end

    'b111xxxXXX1100000:  //lbp rrr, (RRR) / ???      ; when oooo==0 ; lb in program/code space (16-bit ISA only)
    begin
      /*
       * During STAGE_EX:
       *   RRR & (-1)
       *   start reading mem[RRR & (-1)]
       * During STAGE_MEM:
       *   read mem[RRR & (-1)]
       * During STAGE_WB:
       *   rrr <= mem[RRR & (-1)]
       */
      is_mem = '1;
      is_mem_store = '0;
      mem_word_width = '0;
      mem_pc_space = '1;

      alu_op = ALU_AND;

      ri = rrr;
      ri_we = stage_mask[STAGE_WB];

      rl = RRR;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_NEG1;

      reset_on_instr_end = stage_mask[STAGE_WB];
    end
    'b111xxxXXX1100001:  //lwp rrr, (RRR) / ???      ; when oooo==1 ; lw in program/code space (16-bit ISA only)
    begin
      /*
       * During STAGE_EX:
       *   RRR & (-1)
       *   start reading mem[RRR & (-1)]
       * During STAGE_MEM:
       *   read mem[RRR & (-1)]
       * During STAGE_WB:
       *   rrr <= mem[RRR & (-1)]
       */
      is_mem = '1;
      is_mem_store = '0;
      mem_word_width = '1;
      mem_pc_space = '1;

      alu_op = ALU_AND;

      ri = rrr;
      ri_we = stage_mask[STAGE_WB];

      rl = RRR;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_NEG1;

      reset_on_instr_end = stage_mask[STAGE_WB];
    end
    'b111??????1100010:  //di                        ; when oooo==2
    begin
      // Clear the interrupt enable flag.
      int_enable_sel0 = stage_mask[STAGE_EX];
      int_enable_we = stage_mask[STAGE_EX];
    end
    'b111xxx???1100011:  //pop            rrr        ; when oooo==3
    begin
      /*
       * During STAGE_EX:
       *   sp & (-2)
       *   start reading mem[sp & (-2)]
       * During STAGE_MEM:
       *   read mem[sp & (-2)]
       *   sp <= sp - (-2)
       * During STAGE_WB:
       *   rrr <= mem[]
       */
      is_mem = '1;
      mem_word_width = '1;

      alu_op = stage_mask[STAGE_EX] ? ALU_AND : ALU_SUB;
      alu_oe = stage_mask[STAGE_MEM];

      ri = stage_mask[STAGE_MEM] ? SP : rrr;
      ri_we = |stage_mask[STAGE_WB:STAGE_MEM];

      rl = SP;

      imm_sel = IMM_NEG2;
      rr_sel = ALU_RIGHT_IMM;

      reset_on_instr_end = stage_mask[STAGE_WB];
    end
    'b111xxxXXX1100100:  //sbp rrr, (RRR) / ???      ; when oooo==4 ; sb in program/code space (16-bit ISA only)
    begin
      /*
       * During STAGE_EX:
       *   RRR & (-1)
       *   start writing rrr to mem[RRR & (-1)]
       * During STAGE_MEM:
       *   write rrr to mem[RRR & (-1)]
       */
      is_mem = '1;
      is_mem_store = '1;
      mem_word_width = '0;
      mem_pc_space = '1;

      alu_op = ALU_AND;

      rl = RRR;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_NEG1;
      rr = rrr;
      rr_bus_oe = stage_mask[STAGE_EX];

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b111xxxXXX1100101:  //swp rrr, (RRR) / ???      ; when oooo==5 ; sw in program/code space (16-bit ISA only)
    begin
      /*
       * During STAGE_EX:
       *   RRR & (-1)
       *   start writing rrr to mem[RRR & (-1)]
       * During STAGE_MEM:
       *   write rrr to mem[RRR & (-1)]
       */
      is_mem = '1;
      is_mem_store = '1;
      mem_word_width = '1;
      mem_pc_space = '1;

      alu_op = ALU_AND;

      rl = RRR;
      rl_sel = ALU_LEFT_FILE_REG;

      imm_sel = IMM_NEG1;
      rr = rrr;
      rr_bus_oe = stage_mask[STAGE_EX];

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b111??????1100110:  //ei                        ; when oooo==6
    begin
      /*
       * Set the interrupt enable flag.
       * The flag's value will come from data bus' bit 0.
       */
      alu_op = ALU_OR;
      alu_oe = stage_mask[STAGE_EX];
      imm_sel = IMM_NEG1;

      int_enable_sel0 = '0;
      int_enable_we = stage_mask[STAGE_EX];
    end
    'b111xxx???1100111:  //push          rrr         ; when oooo==7
    begin
      /*
       * During STAGE_EX:
       *   sp + (-2)
       *   start writing rrr to mem[sp + (-2)]
       * During STAGE_MEM:
       *   write rrr to mem[sp + (-2)]
       *   sp <= sp + (-2)
       */
      is_mem = '1;
      is_mem_store = '1;
      mem_word_width = '1;

      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_MEM];

      ri = SP;
      ri_we = stage_mask[STAGE_MEM];

      rl = SP;

      rr = rrr;
      imm_sel = IMM_NEG2;
      rr_sel = ALU_RIGHT_IMM;
      rr_bus_oe = stage_mask[STAGE_EX];

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end

    'b111??????1101000:  //add22adc33                ; when oooo==8
    begin
      /*
       * During STAGE_EX:
       *   add r2, r2
       * During STAGE_MEM:
       *   adc r3, r3
       */
      alu_op = stage_mask[STAGE_EX] ? ALU_ADD : ALU_ADC;
      alu_oe = |stage_mask[STAGE_MEM:STAGE_EX];

      ri = stage_mask[STAGE_EX] ? R2 : R3;
      ri_we = |stage_mask[STAGE_MEM:STAGE_EX];
      flags_we = |stage_mask[STAGE_MEM:STAGE_EX];

      rl = stage_mask[STAGE_EX] ? R2 : R3;

      rr = stage_mask[STAGE_EX] ? R2 : R3;
      rr_sel = ALU_RIGHT_FILE_REG;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b111??????1101001:  //cadd24                    ; when oooo==9
    begin
      // add r2, (Carry ? r4 : 0)
      alu_op = ALU_ADD;
      alu_oe = stage_mask[STAGE_EX];

      ri = R2;
      ri_we = stage_mask[STAGE_EX];
      flags_we = stage_mask[STAGE_EX];

      rl = R4;
      rl_sel = ALU_LEFT_IF_CARRY_FILE_REG_ELSE_ZERO; // r4 or 0.

      rr = R2;
      rr_sel = ALU_RIGHT_FILE_REG;
    end
    'b111??????1101010:  //cadd24adc3z               ; when oooo==10
    begin
      /*
       * During STAGE_EX:
       *   add r2, (Carry ? r4 : 0)
       * During STAGE_MEM:
       *   adcz r3
       */
      alu_op = stage_mask[STAGE_EX] ? ALU_ADD : ALU_ADC;
      alu_oe = |stage_mask[STAGE_MEM:STAGE_EX];

      ri = stage_mask[STAGE_EX] ? R2 : R3;
      ri_we = |stage_mask[STAGE_MEM:STAGE_EX];
      flags_we = |stage_mask[STAGE_MEM:STAGE_EX];

      rl = R4;
      rl_sel = stage_mask[STAGE_EX]
               ? ALU_LEFT_IF_CARRY_FILE_REG_ELSE_ZERO
               : ALU_LEFT_ZERO;

      rr = stage_mask[STAGE_EX] ? R2 : R3;
      rr_sel = ALU_RIGHT_FILE_REG;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end
    'b111??????1101011:  //csub34                    ; when oooo==11
    begin
      /*
       * During STAGE_EX:
       *   sub r3, r4
       * During STAGE_MEM:
       *   add r3, (Carry ? r4 : 0)
       */
      alu_op = stage_mask[STAGE_EX] ? ALU_SUB : ALU_ADD;
      alu_oe = |stage_mask[STAGE_MEM:STAGE_EX];

      ri = R3;
      ri_we = |stage_mask[STAGE_MEM:STAGE_EX];
      flags_we = |stage_mask[STAGE_MEM:STAGE_EX];

      rl = stage_mask[STAGE_EX] ? R3 : R4;
      rl_sel = stage_mask[STAGE_EX]
               ? ALU_LEFT_FILE_REG
               : ALU_LEFT_IF_CARRY_FILE_REG_ELSE_ZERO;

      rr = stage_mask[STAGE_EX] ? R4 : R3;
      rr_sel = ALU_RIGHT_FILE_REG;

      reset_on_instr_end = stage_mask[STAGE_MEM];
    end

    endcase
  end

endmodule
