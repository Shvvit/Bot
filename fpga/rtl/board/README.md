# Tang Nano 20K board wrapper

The board wrapper connects the pinned SparrowRV SoC to the Tang Nano 20K (schematic revision 3921).

## Verified board wiring

- FPGA pin 4: SYS_CLK4, 27 MHz oscillator input.
- FPGA pin 88: KEY1/reset input, active-low reset.
- FPGA pin 69: SYS_TX to BL616 UART RX (FPGA UART transmit).
- FPGA pin 70: SYS_RX from BL616 UART TX (FPGA UART receive).
- FPGA pins 15–20: six active-low user LEDs.

Sources:
- Sipeed Tang Nano 20K wiki: https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html
- Tang Nano 20K 3921 schematic: https://dl.sipeed.com/fileList/TANG/Nano_20K/2_Schematic/Tang_Nano_20K_3921_Schematics.pdf

## FPIOA routing

- FPIOA[0] is routed to board pin 69 and configured as UART0_TX (function 7).
- FPIOA[1] is routed to board pin 70 and configured as UART0_RX (input function 2).
- FPIOA[2..7] are routed to board pins 15..20 and configured as GPO0..GPO5 (functions 32..37).

The platform IO driver configures these routes and sets GPIO outputs to push-pull. LED command bit 1 means ON; the driver translates this to a low output because the board LEDs are active-low.

## Clock

The board's pin 4 is the 27 MHz oscillator input. The UART driver uses 27,000,000 Hz to calculate the 115200 baud divider. The timing constraint is 37.037 ns.

Do not use the SparrowRV example's 25 MHz software constant as the physical board clock. The timer conversion factor must use the actual 27 MHz input clock too.

## Deliberate limitations

- The SparrowRV internal JTAG debug interface is held inactive in this first wrapper; FPGA configuration still uses the board's BL616 debugger.
- External interrupts are tied inactive.
- NorFlash control outputs are left unused.
- This is a board-level RTL wrapper, not yet a complete Gowin project or a generated bitstream. The exact Gowin project file, boot image initialization and synthesis/P&R still need to be added and verified.
