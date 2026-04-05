# Interfacing PS/2 keyboard


## Voltage level converters

The PS/2 keyboard operates at 5V levels. If you need to connect it to a
CPU or FPGA whose I/O pins use different voltage levels, e.g. 3.3V (as is
the case with the GOWIN GW2AR-18 FPGA on the Sipeed Tang Nano 20K board),
you'll need a level converter/shifter so as not to burn said I/O pins
with 5V signals.

A popular solution is a bi-directional level converter using a MOSFET
transistor. As there are two signal lines, the data and clock, that
are used to communicate with the keyboard, we'll need two such converters,
one for each signal line.

Each MOSFET-based converter consists of one MOSFET and two resistors.
Here's a sample implementation of such a converter using the BSS138 MOSFET
transistor:

                    +3.3V               +5.0V
                      ^                   ^
                      |                   |
                      *-----.             |
                      |     |             |
                      _>    |             _>
                     <_     |            <_
                 10K  _>    |             _> 10K
                     <_     |  ...       <_
                      _>    |..   ..      _>
                     <     .|________.   <
                      |   .___ ___ ___.   |
                      |   . |   ^   | .   |
    CPU/FPGA side     |  .  |   |   |  .  |     PS/2 Keyboard side
    Clock (Data)  <---*-----*---´   *-----*---> Clock (Data)
                         .  |       |  .
                          . |  |\ | | .
                          . `--| }+-´ .
                           ..  |/ | ..
                             ..   ..
                               ...
                              BSS138


## Solder-less prototyping

If you don't want to make a PCB and solder the level converters yourself,
you can purchase small premade boards with several, often four, converters
on each board that you can just plug together with your CPU/FPGA into a
breadboard and connect them with jumper wires.

You can also find PS/2 sockets that require no soldering.

Here's how I put everything together on a breadboard without soldering
anything:

![ps2kbd.jpg](ps2kbd.jpg)


## Sipeed Tang Nano 20K

Here's how I connect a PS/2 keyboard to a Sipeed Tang Nano 20K board.

            Sipeed Tang Nano 20K
                  Top View
                                          +------------------------------------------+
                    +---+                 | +----------------------+                 |
                +---|USB|--+              | |   +------------+     |                 |
                |   +---+  | ?? 5.0V <----*-|-> | HV         |     |                 |
                |          | ?? GND  <------*-> | GND        |     |                 |
                |          | 76                 |            |     |                 |
                |          | 80                 |            |     |                 |
                |          | 42 PS/2 Data  <--> | LV1    HV1 | <---|-----> 1  2      |
              . |          | 41 PS/2 Clock <--> | LV2    HV2 | <-+ |        **       |
              . |          |                    | LV3    HV3 |   | +--> 3 *    * 4 <-+
              . |          | .                  | LV4    HV4 |   |         *[]*
                |          | .                  |            |   +------> 5    6
    +-> 3.3V ?? |          | .                  |            |
    |    GND ?? |  +----+  |              +---> | LV         |      PS/2 Socket/Female
    |           +--|HDMI|--+              |     +------------+            1 Data
    |              +----+                 |                               3 GND
    |                                     |    4 Level Shifters           4 5V
    +-------------------------------------+    using MOSFETs              5 Clock

I also tie PS/2 socket's shield to the ground.

41 and 42 are the GW2AR-18 FPGA's pin numbers (see the
pin [diagram](https://wiki.sipeed.com/hardware/zh/tang/tang-nano-20k/assets/nano_20k/tang_nano_20k_pinlabel.png)
on this [page](https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html)).


## Things for consideration

There are a few important details and tips:
* Find a low-power PS/2 keyboard. Early ones could draw as much as 275 mA
  of current. However, later PS/2 keyboards could consume as little as 50
  mA. Get one of those 50 mA ones if you don't want to spend time or effort
  making sure you have enough power to even try this out. It'll also be
  easier on the USB port that you may be powering your FPGA device and PS/2
  keyboard off as I do. There are some keyboards that draw 60, 75 or 100 mA,
  which are all better than the heavy and hungry monsters of the distant past
  that would consume upwards of 200 mA. The current is usually shown on the
  back of the keyboard.
* You probably shouldn't hot-plug a PS/2 keyboard. Connect it before powering
  on your system. In the past, hot-plugging a keyboard could ruin your PC's
  PS/2 port. You might as well avoid hot-plugging now.
* Pay attention to pin numbers! The PS/2 socket board that I used has the
  pins numbered/labeled incorrectly (left is confused with right, swapping
  pins 1 and 2, 3 and 4, and 5 and 6, which can be seen on the photo). Use a
  multimeter to find out which socket pins are tied to which board pins.
* Test the converter with a voltage source and a multimeter before you use
  it. Test both ways. Apply 3.3V to the low-voltage in/out, see 5.0V on the
  high-voltage in/out. Then do the reverse, apply 5.0V to the high-voltage
  side and observe 3.3V on the low-voltage side. Check that grounding either
  side lowers the voltage to almost 0V on the other side.
