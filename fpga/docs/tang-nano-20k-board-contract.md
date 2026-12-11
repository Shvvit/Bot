# Tang Nano 20K board integration contract

## Verified board signals

The ASTRA wrapper and constraints use the Tang Nano 20K schematic and Sipeed's official board examples:

| Signal | Gowin package pin | Meaning |
|---|---:|---|
| `clk_27m` | 4 | 27 MHz board clock |
| `resetn` | 88 | KEY1 active-low reset; pulled high when released, low while pressed |
| `fpioa[0]` | 69 | UART TX to the onboard BL616 UART RX |
| `fpioa[1]` | 70 | UART RX from the onboard BL616 UART TX |
| `fpioa[2]` through `fpioa[7]` | 15 through 20 | Six active-low onboard user LEDs |

The official board schematic labels the UART connections `PIN69_SYS_TX` and `PIN70_SYS_RX`. The top-level passes active-low `resetn` directly to SparrowRV's `hard_rst_n`. The board wiki identifies the BL616 as the onboard FPGA JTAG and USB-to-UART debugger. The SDC file defines the 27 MHz input clock.

## FPIOA route required before UART use

The SparrowRV FPIOA module starts output routes at the null function. The UART signals must be configured by software:

- FPIOA output register at `0x20000f00 + 0` = function 7 (`UART0_TX`).
- FPIOA input register at `0x20000f80 + 2` = channel 1 (`UART0_RX`).

ASTRA's `astra_sparrowrv_io_init_mmio()` performs this mapping and configures the six GPIO LED outputs. It runs before `astra_uart0_init()`.

The board wrapper's package pin constraints connect FPIOA channel 0 to package pin 69 and channel 1 to package pin 70. Channels 2 through 7 connect to the six active-low LEDs on package pins 15 through 20. The platform IO driver maps these to GPIO GPO0 through GPO5. This pairing is deliberately explicit: logical FPIOA channel numbers are not physical pin numbers.

## Clock mismatch to resolve in firmware

The Sipeed UART reference uses 27 MHz on package pin 4. The pinned SparrowRV `rtl/config.v` currently defines `CPU_CLOCK_HZ` as 25 MHz. ASTRA firmware must therefore configure UART with `ASTRA_TN20K_CLOCK_HZ` (27 MHz), not rely on the UART peripheral's reset-time default divider. The UART driver writes the divider during initialization.

The wrapper does not change the pinned upstream submodule or its default configuration.

## Remaining blockers before a real boot

- CI now generates a complete 32 KiB IRAM hex image with a reset jump and applies a reproducible `$readmemh` patch to SparrowRV. Gowin synthesis must still confirm BSRAM inference, initialization-file resolution and resource fit.
- The reset/JTAG tie-offs and board constraints still need synthesis review.
- The Gowin project/device configuration and bitstream must be built and checked.
- The UART route must be verified on the actual board with a serial terminal.
- No physical board boot has been claimed.
