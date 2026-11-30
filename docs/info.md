<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

#INPUTS
From the input  wire ui_in, the first two bits will be used to determine the mode the chip will work:
- 00 : No mode selected for the shield
- 01 : Mode 1 --> 7-segment display decoder
- 10: Mode 2 -->  16-segment display decoder
- 11: Mode 3 -->  2-bit Full Adder

#MODE 1 --> 7-segment display decoder
This mode will work based on the work of the Verilog Code for Common Cathode of this website: https://www.luisllamas.es/en/verilog-7-segment-decoder/

Remember the two first inputs of wire ui_in are reserved for mode selection. The input wire number mentioned in the Verilog Code for Common Cathode should be configured from the third to the sixth input of wire ui_in.

#MODE 2 --> 16-segment display decoder
Based this mode on MODE 1 with the difference that output should be configured to a 16-segment display. For the output to the 16-segment display use wire ou_out as the first 8 segments and complete the other 8 segments using the wire uio_out. Be sure for this last 8 outputs to activate wire uio_oe to "1" to enable path as output.

Remember the two first inputs of wire ui_in are reserved for mode selection. The input wire for the hex number to be display should be configured from the third to the sixth input of wire ui_in.

#MODE 3 --> 2-BIT FULL ADDER

Remember the two first inputs of wire ui_in are reserved for mode selection. The input for this 2-bit full adder shoud be configured starting from the third input of wire ui_in.

Configure the functionalty as a 2-bit Full Adder using the next configuration:
- Confire third and fourth input in wire ui_in for the first 2-bit inputs of the full adder
- Confire fifth and sixth input in wire ui_in for the next 2-bit inputs of the full adder
- Configure output of full adder in the wire uo_out

## How to test

You can use the tb-verilog.v to test the code in Easy Eda.

## External hardware

You will need a 7-segmend display and 16-segment display common anode components and resistors for Mode 1 and 2. For Mode 3 you will need 5 leds and resistors.
