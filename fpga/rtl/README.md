# ASTRA RTL integration

The first target is PicoRV32 using the official Sipeed Tang Nano 20K example as a reference design.

Do not place guessed register maps or board pin assignments here. The first RTL milestone will be a reviewed wrapper with:
- reset synchronization and a documented reset polarity;
- a verified clock input and timing constraint;
- PicoRV32 native memory interface;
- a small on-chip boot RAM;
- UART TX console;
- a defined trap output/debug signal.

External SDRAM, HDMI, microSD and networking are later peripherals. Each must have an independently tested controller and an explicit address-map entry before the kernel driver is written.
