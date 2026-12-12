# SparrowRV UART hardware contract

This note is based on the SparrowRV submodule pinned by this repository at
`2b74868f0e0f5ec80b7b6dbcf1d502c0e8b5dff0`, specifically:

- `rtl/config.v`
- `rtl/perips/sysio/sysio.v`
- `rtl/perips/sysio/uart.v`
- `bsp/lib/include/uart.h`
- `bsp/lib/include/fpioa.h`

## Verified reference SoC values

| Item | Value | Evidence |
|---|---:|---|
| CPU clock | 25,000,000 Hz | `rtl/config.v`, `CPU_CLOCK_HZ` |
| SYSIO base | `0x20000000` | `bsp/lib/include/uart.h` |
| UART0 base | `0x20000000` | `UART0_BASE` |
| UART1 base | `0x20000100` | `UART1_BASE` |
| CTRL | `+0x00` | `uart.v` |
| STATUS | `+0x04` | `uart.v` |
| BAUD divider | `+0x08` | `uart.v` |
| TXDATA | `+0x0c` | `uart.v` |
| RXDATA | `+0x10` | `uart.v` |

STATUS bit 0 is TX busy (1 means busy). STATUS bit 1 is RX data ready. CTRL bit 0 enables TX and bit 1 enables RX. The reference BSP initializes CTRL to `0x3` and sets the divider to `CPU_CLOCK_HZ / baud`.

For 115200 baud at 25 MHz, the reference divider is integer 217. The UART implementation uses a 16-bit divider.

## FPIOA is not optional

The UART peripheral's TX/RX signals are routed through SparrowRV's FPIOA block. The BSP reference maps the logical UART0 TX/RX functions to FPIOA indices, but that is not proof of the physical Tang Nano 20K header pins or the onboard BL616 USB-UART wiring.

Before using UART on the board, the ASTRA board wrapper must:
1. Confirm which FPGA package pins connect to the board's USB-UART bridge and/or accessible header.
2. Configure FPIOA input and output routes to those exact pins.
3. Include verified pin constraints for the GW2AR-18 package.
4. Verify TX/RX electrically and with a loopback test.

Do not infer physical pin numbers from the FPIOA logical function IDs.

## Driver safety

ASTRA's host-testable UART driver uses the register offsets and status bits above. Blocking transmit has a finite poll limit and reports timeout instead of hanging the kernel forever. Host tests validate register-level driver behavior; they do not prove that the board pins are routed or that the physical UART works.


## Receive error reporting limitation

The pinned UART RTL exposes only TX-busy and RX-ready status bits. Its receiver samples the start/data-bit sequence and raises RX-ready after the final data bit; it does not expose framing-error, parity-error or overrun flags, and it does not validate the stop bit. The ASTRA driver therefore cannot report those error classes without changing the UART peripheral RTL and its register contract. For the first 1.0 board release, use the documented 8-N-1 link and treat malformed/framing-error detection as a known limitation, not as a driver feature.
