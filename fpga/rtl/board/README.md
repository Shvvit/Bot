# Tang Nano 20K board integration

The canonical board wrapper and constraints are:
- fpga/rtl/astra_tang_nano_20k_top.v
- fpga/rtl/astra_tang_nano_20k.cst
- fpga/rtl/astra_tang_nano_20k.sdc

They connect the pinned SparrowRV SoC to Tang Nano 20K schematic revision 3921.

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

## Clock and reset

SYS_CLK4 is 27 MHz. The SDC constraint is 37.037 ns, and the UART driver uses 27,000,000 Hz to calculate the 115200 baud divider. KEY1 is active-low; the top wrapper passes resetn directly to SparrowRV's hard_rst_n.

## Deliberate limitations

- The SparrowRV internal JTAG debug interface is held inactive; FPGA configuration still uses the board's BL616 debugger.
- External interrupts are tied inactive.
- NorFlash control outputs are left unused.
- The board wrapper compiles in Icarus Verilog, but no Gowin bitstream or physical board boot has been verified.
- CI generates a 32 KiB IRAM readmemh image with a reset-vector jump at address 0 and the ASTRA application at 0x2000. This direct-start image bypasses the upstream boot/ISP ROM; Gowin BSRAM initialization still needs synthesis verification.
