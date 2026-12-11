# ASTRA RTL integration

## CPU source

SparrowRV is pinned as a Git submodule at vendor/SparrowRV. Its upstream repository is MIT-licensed; preserve its LICENSE and copyright notice. The submodule is pinned to commit 2b74868f0e0f5ec80b7b6dbcf1d502c0e8b5dff0.

SparrowRV documents RV32IMZicsr, machine-mode interrupt support and an AXI4-Lite SoC. The project also reports that parts of CSR, bus and interrupt logic remain under debug, so this is a candidate core that must be validated, not a certified CPU implementation.

PicoRV32 remains a fallback option because Sipeed also publishes a Tang Nano 20K demo with a small BRAM and UART.

## ASTRA wrapper requirements

Do not place guessed register maps or board pin assignments here. The first RTL milestone will be a reviewed wrapper with:
- reset synchronization and a documented reset polarity;
- a verified clock input and timing constraint;
- SparrowRV core and AXI4-Lite interconnect;
- small on-chip instruction/data RAM;
- UART console;
- verified timer and interrupt wiring;
- a defined trap/debug signal.

External SDRAM, HDMI, microSD and networking are later peripherals. Each must have an independently tested controller and an explicit address-map entry before the kernel driver is written.
