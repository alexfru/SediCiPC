# SediCi PC


## About

The SediCi PC is a simple 16-bit PC based on the SediCiPUv2 CPU (the mini
variant, see [ISA](doc/SediCiPUv2.md)), implemented in an FPGA (initially,
[Sipeed](https://sipeed.com) [Tang Nano 20K](https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html)
with a [GOWIN](https://www.gowinsemi.com) FPGA (GW2AR-18)).

Currently it features:
- [SediCiPUv2 CPU](https://github.com/alexfru/SediCiPUv2), running at up to
  27 MHz with 4-6 clock cycles per instruction (currently, there's no
  pipeline)
- LEDs output
- Push button input
- Periodic timer
- UART I/O
- UART boot loader (in ROM), capable of loading programs in a HEX format
- SD card I/O (currently, reads only)
- Video output:
  - VGA(ish) text and graphics modes (atop the 640 x 480 resolution):
    - text 80 x 30 (default)
    - text 80 x 60
    - text 40 x 30
    - graphics 320 x 240 x 1BPP
    - graphics 320 x 240 x 2BPP (warm colors: black, green, red, yellow)
    - graphics 320 x 240 x 2BPP (cool colors: black, cyan, magenta, white)
    - graphics 320 x 240 x 4BPP
  - all modes select colors from a programmable 16-color palette with
    5 bits per each of the red, blue and green components:
    - 4BPP mode and text modes access all palette colors 0 through 15
    - 1BPP mode accesses palette colors 0 (black) and 15 (white)
    - 2BPP modes access these palette colors:
      - mode with warm colors:
        - 0 (black), 10 (bright green), 12 (bright red) and 14 (bright yellow)
      - mode with cool colors:
        - 0 (black), 11 (bright cyan), 13 (bright magenta) and 15 (white)
  - text modes currently use a fixed 8x8 font (hardware-scaled for the number
    of rows and columns). The [font](https://github.com/alexfru/512_8)
    contains 512 different characters offering support for 50+ languages in
    Latin, Greek, Cyrillic and Hebrew scripts. Each character in every text
    mode occupies 16 bits: 9 bits select one of the 512 font characters and
    7 bits select the foreground and background colors (the foreground uses
    4 bits and can be any of all 16 colors of the palette and the background
    uses 3 bits and can be any of colors 0 through 7 of the 16-color palette)
  - all modes offer a blinking cursor with a programmable shape (hidden,
    underbar, block)
  - the number of visible lines can be programmatically reduced from 480 to
    400 or even fewer to use less RAM for the video buffer and thus have more
    for the rest of your program
- RAM: depends on the particular FPGA chip/board (up to 80 KB or so on Sipeed
  Tang Nano 20K)

This is my first project in (System) Verilog and the code may be less
idiomatic than it should be and may also have some other deficiencies.


## Demonstrations/screenshots

See [demos_screenshots.md](doc/demos_screenshots.md).


## Building FPGA code

### GOWIN FPGA

Download and install [GOWIN](https://www.gowinsemi.com) FPGA Designer
V1.9.11.01 Education or newer. In the process, you will likely need to agree
to and install FTDI drivers to enable UART communication with your FPGA
device over USB.

Open the **SediCiPC.gprj** project in the Designer and click the **Run All**
button. When the compilation is finished without fatal errors and the
bitstream file is generated, click the **Programmer** button to start the
programmer. In Programmer, click the **USB Cable Setting** button to find
your FPGA device and then click **Save**. Now that Programmer knows how to
communicate with the FPGA device, click the **Program/Configure** button to
load/program the bitstream file to the device.

The device should start running the SediCi PC.


## Using SediCi PC

Currently, most communication with the SediCi PC is done over UART. You
can install and use PuTTY (or a similar terminal emulator) for said
communication. You will need to select your FPGA device's USB serial port
(COM5-ish?) and configure it for: 115200 bits per second, 8 data bits,
1 stop bit, no parity, no flow control.

If you (re)load the bitstream file into your FPGA device or, once it has
already been loaded, reset the device with the reset button (push-button
S1 on Sipeed Tang Nano 20K) while PuTTY is connected, the SediCi PC will
greet you with a simple message:

    UARTBOOT

At this moment you can copy and paste any of the test HEX files from the
**tests** directory into PuTTY and the test should start shortly. All tests
quit to the boot loader either almost immediately or wait for you to press
q or Escape. This lets you run tests one after another without having to
reset the SediCi PC.


## Modifying and compiling test programs for SediCi PC

See [tests.md](tests/tests.md).

