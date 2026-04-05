# Demonstrations/screenshots of select test


## text80x30_font.hex

![text80x30_font.jpg](text80x30_font.jpg)

Note, this HEX file contains only data for the video memory and no code and
it expects the current video mode to be text 80 x 30, which is the default
one.


## tst_sdc.hex

![tst_sdc.jpg](tst_sdc.jpg)


## tst_shapes.hex

![tst_shapes.jpg](tst_shapes.jpg)


## tst_ustty.hex

![tst_ustty.jpg](tst_ustty.jpg)

For this test, first load tst_80x60txt.hex to set the 80 x 60 text mode, then
load tst_ustty.hex. You can now copy and paste [pangrams.txt](../tests/pangrams.txt)
and [code_pages.txt](../tests/code_pages.txt) to your terminal emulator (e.g.
PuTTY) to reproduce this picture. You may need to configure the terminal
emulator to use UTF-8.

Note, if you paste enough text to cause screen scrolling, some text
characters will get lost because screen scrolling is currently done in
software and as such isn't fast while the UART RX FIFO isn't large enough to
accumulate quickly arriving characters (slower UART bit rate may help).


## tst_ps2kbd.hex

For this test you'll need a PS/2 keyboard appropriately connected to your
FPGA device. For details on which keyboard to use and how to connect it,
follow [ps2kbd.md](ps2kbd.md).

Here's what it looks like in my case:
![ps2kbd.jpg](ps2kbd.jpg)

Once you load tst_ps2kbd.hex and press and release the left Ctrl and then
press and release the right Ctrl and then press and release the letter 'a'
key, you should get output something like the following:

    This will read PS/2 keyboard scan codes. Use q (UART) to quit...
    14 F0 14 E0 14 E0 F0 14 1C F0 1C

The hexadecimal numbers shown are the `make` and `break` scancodes of the
pressed and released keys. There are several possible arrangements of how
scancodes are assigned to keys. The one shown here is known as `Set 2`.
All 101+-key keyboards should use `Set 2` by default.
