<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

An 8-bit synchronous SPI ALU using 4 inputs (enable, sck, cs_n, mosi) and 4 outputs (miso, carry_out, overflow, zero). All logic runs on posedge sck over a 26-pulse frame: pulses 0..18 shift in a 3-bit opcode (ADD, SUB, AND, OR, XOR, NOT, SHL, SRA) and two 8-bit operands (A, B), pulse 18 computes the result and status flags (carry_out, overflow, zero) while driving MSB onto miso, and pulses 19..25 shift out the remaining 7 result bits.

## How to test

Connect the ESP32 controller, 20x4 I2C LCD display, four pushbuttons (0, 1, SEND, BACK) and common ground to the 8 SPI and flag pins or use another ALU-compatible SPI Master device.

Enter the 3-bit opcode, 8-bit operand A and operand B via pushbuttons (operand B is skipped automatically for unary ops NOT, SHL, and SRA), then press SEND to transmit the 26-pulse frame.

Read the 8-bit binary, signed decimal, hexadecimal result, and C/V/Z flags on the 20×4 LCD or serial monitor (9600 baud).

## External hardware

ESP32 DevKit microcontroller or ALU-compatible SPI Master device

20×4 I2C LCD display

Four pushbuttons (0, 1, SEND, BACK) and jumper wires with common GND
