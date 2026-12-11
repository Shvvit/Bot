# SparrowRV reference platform map

This map is extracted from the pinned SparrowRV RTL sources, not guessed from a different board.

## Memory regions

| Region | Base | Size | Source |
|---|---:|---:|---|
| Instruction RAM | 0x00000000 | 32 KiB | rtl/config.v + rtl/core/iram.v |
| Data SRAM | 0x10000000 | 16 KiB | rtl/config.v + rtl/perips/sram.v |
| System I/O | 0x20000000 | peripheral window | rtl/perips/axi4lite_2mt16s.v + rtl/perips/sysio/sysio.v |

The reset PC is 0x00000000. The reference linker script reserves the first 8 KiB of instruction RAM for boot/ISP and places the application at 0x00002000. This must be retained only if the final boot flow uses that same IRAM layout.

## System I/O peripheral windows

The SYSIO decoder uses address bits [11:8] to select a peripheral and each peripheral receives a 0x100-byte window.

| Peripheral | Base |
|---|---:|
| UART0 | 0x20000000 |
| UART1 | 0x20000100 |
| SPI0 | 0x20000200 |
| SPI1 | 0x20000300 |
| GPIO | 0x20000400 |
| FPIOA | 0x20000F00 |

Register offsets and access widths must be read from each peripheral RTL before writing drivers. ASTRA now has a UART0 driver at the verified UART0 window, an FPIOA route for UART0 and GPO0..GPO5, and a GPIO driver for the six active-low LEDs. The shell still uses injected callbacks rather than hard-coding MMIO itself.

## Clock and timer notes

The SparrowRV RTL config contains a 25 MHz software constant. The ASTRA Tang Nano 20K wrapper uses SYS_CLK4 on package pin 4, documented as 27 MHz, and the UART driver is initialized with 27,000,000 Hz (divider 234 at 115200 baud). Timer conversion must also use the actual 27 MHz board clock. Reconcile the upstream core's compile-time clock metadata before using timer-based scheduling.

SparrowRV implements machine CSRs including mstatus, mie, mtvec, mscratch, mepc, mcause and mtval. Its timer uses project-specific CSRs mtime, mtimecmp and mcctr; do not treat these as standard memory-mapped peripherals. Confirm the timer enable and compare semantics in the pinned CSR RTL before enabling timer interrupts.

## Hardware integration gate

- Keep this map behind the SparrowRV platform header.
- Recheck it if the interconnect, SoC wrapper or peripheral decoder changes.
- Do not use any of these addresses with PicoRV32 or a different top-level SoC.
- Verify reset, clock, UART pins, timer IRQ and external interrupt wiring in the actual Tang Nano 20K wrapper.
