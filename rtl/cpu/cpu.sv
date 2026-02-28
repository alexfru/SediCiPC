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
 * CPU, top module.
 */

`include "stage.vh"
`include "immdecoder.vh"
`include "alu.vh"
`include "regfile.vh"
`include "asm.vh"
`include "vga.vh"

module Cpu
(
  input clk,
  input rst,

  output mem_cs, mem_oe, mem_we, mem_wide,
  output [21:0] mem_addr, // expecting synchronous memory
  inout [15:0] data_bus, // memory's in/out's connect to data bus

  output sys_reg_oe, sys_reg_we,
  output [15:0] sys_reg_addr, // memory selector regs and other system regs
                              // connect to data bus too

  input [5:0] irq_i,

  output [5:0] debug_leds
);

  wire reset_on_instr_end;
  wire [5:0] stage_mask;
  Stage #(.DRY_CYCLES(1/*4095 for PLL stabilization*/)) stage(.clk(clk), .rst(rst), .reset_on_instr_end(reset_on_instr_end), .stage_mask(stage_mask));

  wire [15:0] addr_bus;
  wire addr_bus_pc_space;

  wire [15:0] ir;
  wire ir_we;
  wire invoke_isr;
  GeneralReg grir(.clk(clk), .rst(1'b0), .oe(1'b0), .we(ir_we), .d(invoke_isr ? `swi(31) : data_bus), .qe(data_bus), .q(ir));

  wire [2:0] mem_sel = {!addr_bus_pc_space, addr_bus[15:14]};
  wire [7:0] mem_block;
  assign mem_addr = {mem_block, addr_bus[13:0]};

  wire pc_ce;
  wire [15:0] pc;
  wire [15:0] dbg_r0, dbg_r1, dbg_r2, dbg_r3, dbg_r4, dbg_r5, dbg_sp;

  wire ri_we, rr_sel, rr_bus_oe, last_pc_bus_oe;
  wire [1:0] rl_sel;
  wire [2:0] ri, rl, rr;
  wire [15:0] rl_o, rr_o;
  wire int_enable_o;
  RegFile rf
  (
    .clk(clk),
    .rst(rst),

    .pc_ce(pc_ce),

    .ri(ri),
    .ri_we(ri_we),

    .rl(rl),

    .rr(rr),
    .rr_bus_oe(rr_bus_oe),
    .last_pc_bus_oe(last_pc_bus_oe),
    .pc0(int_enable_o),

    .data_bus(data_bus),
    .pc(pc),

    .rl_o(rl_o),
    .rr_o(rr_o),

    .dbg_r0(dbg_r0), .dbg_r1(dbg_r1), .dbg_r2(dbg_r2), .dbg_r3(dbg_r3), .dbg_r4(dbg_r4), .dbg_r5(dbg_r5), .dbg_sp(dbg_sp)
  );

  wire [2:0] imm_sel;
  wire [15:0] imm;
  wire flags_carry, flags_zero, flags_sign, flags_signed_overflow; // flags reg outs
  ImmDecoder imm_decoder
  (
    .instr(ir),
    .sel(imm_sel),

    .flags_carry(flags_carry),
    .flags_zero(flags_zero),
    .flags_sign(flags_sign),
    .flags_signed_overflow(flags_signed_overflow),

    .imm(imm)
  );

  wire [3:0] alu_op;
  wire alu_oe;
  wire [15:0] alu_o;
  assign sys_reg_addr = alu_o;
  wire alu_o_pc_space = mem_pc_space; // in program/code space
  wire alu_carry, alu_zero, alu_sign, alu_signed_overflow; // ALU outs
  wire [15:0] delay_reg;
  wire delay_reg_pc_space;
  GeneralReg grdr(.clk(clk), .rst(1'b0), .oe(1'b0), .we(1'b1), .d(alu_o), .qe(), .q(delay_reg));
  GeneralReg #(.WIDTH(1)) grdrpcspc(.clk(clk), .rst(1'b0), .oe(1'b0), .we(1'b1), .d(alu_o_pc_space), .qe(), .q(delay_reg_pc_space));

  Alu alu
  (
    // TBD??? clean this up.
`ifdef UNDEFINED
    .l((rl_sel == ALU_LEFT_DELAY_REG) ? delay_reg :
       (rl_sel == ALU_LEFT_FILE_REG) ? rl_o :
       (rl_sel == ALU_LEFT_IF_CARRY_FILE_REG_ELSE_ZERO) ? (flags_carry ? rl_o : '0) :
       /*ALU_LEFT_ZERO*/'0),
    .r((rr_sel == ALU_RIGHT_FILE_REG) ? rr_o : /*ALU_RIGHT_IMM*/imm),

    .op(alu_op),
`else
    /*
     * Compute `sp-2` for `push simm7`, make it available in `delay_reg`
     * at `STAGE_EX`.
     */
    .l(stage_mask[STAGE_FETCH1] ? dbg_sp : ((rl_sel == ALU_LEFT_DELAY_REG) ? delay_reg :
       (rl_sel == ALU_LEFT_FILE_REG) ? rl_o :
       (rl_sel == ALU_LEFT_IF_CARRY_FILE_REG_ELSE_ZERO) ? (flags_carry ? rl_o : '0) :
       /*ALU_LEFT_ZERO*/'0)),
    .r(stage_mask[STAGE_FETCH1] ? 16'hFFFE : ((rr_sel == ALU_RIGHT_FILE_REG) ? rr_o : /*ALU_RIGHT_IMM*/imm)),

    .op(stage_mask[STAGE_FETCH1] ? ALU_ADD : alu_op),
`endif
    .carry_in(flags_carry),

    .oe(alu_oe),

    .eo(data_bus),
    .o(alu_o),
    .carry_out(alu_carry),
    .zero_out(alu_zero),
    .sign_out(alu_sign),
    .signed_overflow_out(alu_signed_overflow)
  );

  wire [5:0] neg_irq_clr, irq_mask, irq_o;
  wire flags_sel_input_databus, flags_we, flags_oe;
  Flags flags
  (
    .clk(clk),
    .sel_input_iodata(flags_sel_input_databus),
    .we(flags_we),
    .oe(flags_oe),

    .carry_in(alu_carry),
    .zero_in(alu_zero),
    .sign_in(alu_sign),
    .signed_overflow_in(alu_signed_overflow),

    .iodata(data_bus),

    .carry_out(flags_carry),
    .zero_out(flags_zero),
    .sign_out(flags_sign),
    .signed_overflow_out(flags_signed_overflow),

    .irq_o(irq_o),
    .neg_irq_clr(neg_irq_clr),
    .irq_mask(irq_mask)
  );

  wire int_enable_sel0, int_enable_we;
  Irqs irqs
  (
    .clk(clk),
    .rst(rst),

    .neg_irq_clr(neg_irq_clr),
    .irq_mask(irq_mask),
    .irq_i(irq_i),
    .irq_o(irq_o),

    .int_enable_i(int_enable_sel0 ? '0 : data_bus[0]),
    .int_enable_we(int_enable_we),
    .int_enable_o(int_enable_o),
    .invoke_isr(invoke_isr)
  );

  wire is_mem, is_mem_store, mem_word_width, mem_pc_space, addr_sel;
  InstrDecoder instr_decoder
  (
    .stage_mask(stage_mask),
    .instr(ir),

    .is_mem(is_mem),
    .is_mem_store(is_mem_store),
    .mem_word_width(mem_word_width),
    .mem_pc_space(mem_pc_space),

    .alu_op(alu_op),
    .alu_oe(alu_oe),

    .ri(ri),
    .ri_we(ri_we),

    .rl(rl),
    .rl_sel(rl_sel),

    .imm_sel(imm_sel),

    .rr(rr),
    .rr_sel(rr_sel),
    .rr_bus_oe(rr_bus_oe),
    .last_pc_bus_oe(last_pc_bus_oe),

    .flags_sel_input_databus(flags_sel_input_databus),
    .flags_we(flags_we),
    .flags_oe(flags_oe),

    .addr_sel(addr_sel),

    .int_enable_sel0(int_enable_sel0),
    .int_enable_we(int_enable_we),

    .sys_reg_oe(sys_reg_oe),
    .sys_reg_we(sys_reg_we),

    .reset_on_instr_end(reset_on_instr_end)
  );

  assign addr_bus = |stage_mask[STAGE_FETCH1:STAGE_FETCHZ]
                    ? pc
                    : ((addr_sel == ADDR_DELAY_REG)
                       ? delay_reg
                       : /*ADDR_ALU*/alu_o);
  assign addr_bus_pc_space = |stage_mask[STAGE_FETCH1:STAGE_FETCHZ] |
                             ((addr_sel == ADDR_DELAY_REG)
                              ? delay_reg_pc_space
                              : /*ADDR_ALU*/alu_o_pc_space);
  assign pc_ce = stage_mask[STAGE_FETCH0];
  assign ir_we = stage_mask[STAGE_FETCH1];
  assign mem_cs = |stage_mask[STAGE_FETCH0:STAGE_FETCHZ] |
                  (is_mem & |stage_mask[STAGE_MEM:STAGE_EX]);
  assign mem_oe = stage_mask[STAGE_FETCH1] |
                  (stage_mask[STAGE_WB] & is_mem & !is_mem_store);
  assign mem_we = stage_mask[STAGE_EX] & is_mem_store;
  assign mem_wide = |stage_mask[STAGE_FETCH1:STAGE_FETCHZ] ? '1 : mem_word_width;

  MemSelRegs
  #(
    .REG_CNT(8),
    .WIDTH(8),
    .BASE_ADDR(/*`MEMSEL_BASE_ADDR is always 0*/16'h00_00)
  ) mem_sels
  (
    .clk(clk),
    .rst(rst),

    .addr(sys_reg_addr),
    .iodata(data_bus),
    .oe(sys_reg_oe),
    .we(sys_reg_we),

    .sel(mem_sel),
    .block(mem_block)
  );

`ifndef UNDEFINED
  assign debug_leds[2:0] = ~/*pc*//*ir*//*addr_bus*/dbg_r0[2:0];
  assign debug_leds[5:3] = ~stage_mask[2:0];
`else
  assign debug_leds[5:0] = ~{invoke_isr, irq_o[0], irq_mask[0], neg_irq_clr[0], int_enable_o, manual_clk};
`endif

endmodule
