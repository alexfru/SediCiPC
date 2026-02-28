# Tests


## About

Contained herein are several tests showing SediCi PC features.

The tests are written in assembly language. More on this below.


## Assembler

The tests are written in assembly language. The assembler that assembles
them is a C program that leverages C compiler's parsing and expression
evaluation and heavily uses C macros. The assembler is rather crude and
rough around the edges.

In essence, since SediCi CPU instructions are all 16-bit long, it's possible
to fill a C array of 16-bit integers with encoded instructions and store
this array to a file and this is what the assembler does. The assembler is
basically a C program that contains such an array and a long list of values
initializing the array (plus some helper code).

The macros like `xor()`, `addi()` and `const16()` provide values that
initialize the aforementioned array. If the C compiler can't evaluate every
macro as a constant, it will generate error messages consistent with a C
compiler but odd-looking for an assembler.

This design of the assembler explains why the assembly syntax is slightly
uncommon, such that instead of writing `add r0, r1, 8` you need to write
`addi(r0, r1, 8),`. Note the extra parentheses, the trailing comma and the
`i` suffix appended to `add` (the suffix is needed to distinguish two
variants of the instruction, `add reg1, reg2, simm7` and `add reg1, reg2`,
that is, `addi()` and `add()` are distinct macros with a different number
and kinds of arguments but typical assemblers can usually automatically
figure out which instruction is meant in cases like this).

Also, there are some inconsistencies in the assembler. For example, you have
to have a traling comma after an instruction that doesn't reference a label
by name, but you don't put a traling comma after a label macro or an
instruction that does reference a label by name:

    ...
      jal15_label(draw_solid_box) // fill/clear screen
    
    label(set_video_mode_success)
      li(r0, 0),
      j_label(set_video_mode_done)
    
    label(set_video_mode_err)
      li(r0, -1),
    
    label(set_video_mode_done)
      lw(r1, sp, 0),
    ...

The assembler is located in a header file, [asm.h](asm.h).


## Assembling a test

First you'll need to compile [bin2hex.c](bin2hex.c) like so:

    gcc -std=c99 -O2 -Wall -Wextra -pedantic bin2hex.c -o bin2hex[.exe]

You'll need `bin2hex` to convert a plain binary containing machine code
output from the assembler into a HEX format understood by the UART boot
loader.

Then you can assemble a test (e.g. [tst_leds.c](tst_leds.c)):

    gcc -std=c99 -O1 -Wall tst_XXX.c -o tst_XXX[.exe]

tst_XXX[.exe] will output machine code to the tst_XXX.bin file and also
produce tst_XXX's listing on the standard output.

The machine code from tst_XXX.bin can be further converted into a
UART-bootable hex file like so:

    bin2hex [-in tst_XXX.bin] <-out tst_XXX.hex> [-pa PA] [-ep EP]

where **PA** is a 24-bit physical address in SediCi PC's memory and
**EP** is a 24-bit entry point.

**PA** of 0x200000 corresponds to the beginning of RAM.

**EP**'s 16 least significant bits provide CPU's **PC** register value.  
**EP**'s 8 most significant bits provide the physical 16 KB memory block
number containing the entry point (block 0x80 corresponds to the beginning
of RAM).  
Bits 15-14 of **PC** tell which memory selector register (0 through 3) will
hold said 16 KB block number.

When chosing **PA**, note that the video buffer starts at the beginning of
RAM, at physical address 0x200000. The default video mode is the 80x30 text
mode with every character occupying 2 bytes, which amounts to 80 \* 30 \*
2 = 4800 = 0x12C0 bytes. You don't want your program loaded between **PA**'s
of 0x200000 and 0x2012C0 if you intend to use the default video mode or you
don't want the screen to show "randomly" colored "random" characters. A
number of tests here go as far to specify **PA** = 0x202580, which allows
for the 80x60 text mode (80 \* 60 \* 2 = 9600 = 0x2580 bytes).

If you intend to make the entry point at the **PA** you've chosen to load
your program at,  
**EP**'s 8 most significant bits = **PA** / 16384,  
**EP**'s 14 least significant bits = **PA** % 16384,  
**EP**'s bits 15-14 should select where in the logical program/code address
space the program starts (0 for below 16KB, 1 for between 16KB and 32KB, 2
for between 32KB and 48KB and 3 for above 48KB). If you choose a value other
than 0 for bits 15-14, you'll be able to go back to the UART boot loader by
jumping to address 0.

So, for **PA** = 0x202580,  
**EP**'s 8 most significant bits = 0x202580 / 16384 = 128 = 0x80,  
**EP**'s 14 least significant bits = 0x202580 % 16384 = 9600 = 0x2580,  
**EP**'s bits 15-14 = 1 (for UART boot loader to be accessible).  
With this you arrive at **EP** = 0x802580 + 1 * 16384 = 0x806580.


## Extending ranges of immediate operands in assembly code

A number of instructions include an immediate operand, a signed or unsigned
integer, 4 to 11 bits long.

Sometimes you wish the immediate had more bits. One example of this would be
when you're writing a subroutine and it grows too big such that it becomes
impossible to use the regular `j` and `j<cond>` instructions to jump from
one part of the subroutine to another because these instructions only have
8-bit and 7-bit immediates, respectively (with jump ranges of -128 to +127
and -64 to +63 instructions, respectively).

When you give an instruction an immediate value that can't be encoded in the
limited number of immediate bits, the C compiler should terminate with an
error something like `error: size of unnamed array is negative`. Instructions
may have other restrictions on the operands that manifest as this same error.

With the help of additional instructions, it's always possible to "extend"
the immediates. Sometimes, it's just that, an extra instruction. Other times
it's that and/or clobbering of the **R5** register, which gets a constant
loaded into it.

There are a few macros that facilitate extension of immediates. You can
substitute those in place of simple instructions with non-extended
immediates.

Substitutions to extend the range of jumps and other PC-relative
instructions:

| Instr with short imm  | Alternative             | Alternative's details            |
| --------------------- | ----------------------- | -------------------------------- |
| j_label(name)         | jal_label(name)         | clobbers R5; +1023/-1024 instr's |
| j_label(name)         | j15_label(name)         | clobbers R5; full range          |
| j\<cond\>_label(name) | j\<cond\>8_label(name)  | +127/-128 instr's                |
| j\<cond\>_label(name) | j\<cond\>11_label(name) | clobbers R5; +1023/-1024 instr's |
| jal_label(name)       | jal15_label(name)       | full range                       |
| larpc_label(rrr,name) | larpc15_label(rrr,name) | full range                       |

Note, `larpc_label()` ("Load Address Relative to PC") loads the address of a
label into a register by adding a constant to **PC**. This helpful
pseudo-instruction is just an add instruction in disguise.

Substitutions to extend immediates in ALU (and some other) instructions:

| Instr with short imm  | Alternatives                        | Alternatives' details   |
| --------------------- | ----------------------------------- | ----------------------- |
| li(rrr,simm9)         | li16(rrr,imm16)                     | clobbers flags          |
| addi(rrr,rrr,simm7)   | addi16(rrr,imm16)                   | see note on flags below |
| cmpi(rrr,simm7)       | cmpi9(rrr,simm9), cmpi16(rrr,imm16) | clobber R5
| andi(rrr,imm7)        | andi9(rrr,simm9), andi16(rrr,imm16) | clobber R5
| ori(rrr,imm7)         | ori9(rrr,simm9), ori16(rrr,imm16)   | clobber R5
| xori(rrr,imm7)        | xori9(rrr,simm9), xori16(rrr,imm16) | clobber R5
| pushi(simm7)          | pushi9(simm9), pushi16(imm16)       | clobber R5

Note, the `addi16(rrr,imm16)` macro expands into two addition instructions,
`addi(rrr,RRR,simm7)` and `addu(rrr,imm9)`. If you're interested in the
O(verflow) or C(arry) flags after `addi16(rrr,imm16)`, you'll see them
according to `addu(rrr,imm9)` and generally they will be different from
what you'd get from loading a 16-bit constant into e.g. R5 and then adding
R5 to another register.
