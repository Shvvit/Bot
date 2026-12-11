# ASTRA softcore decision: PicoRV32

## Decision

Use PicoRV32 as the first CPU target for ASTRA-OS on Tang Nano 20K.

Reason: Sipeed publishes a Tang Nano 20K example containing a PicoRV32 implementation, a simple UART, a Gowin project and a working serial "Hello World" firmware. This is a more reproducible starting point than inventing a CPU-to-board integration from scratch.

Reference project:
- https://github.com/sipeed/TangNano-20K-example/tree/main/picorv32
- Core upstream: https://github.com/YosysHQ/picorv32

## What the reference proves

The reference top-level design instantiates PicoRV32, a 4096-word x 32-bit on-chip RAM (16 KiB) and a simple UART transmit register at address 0x10000000. Its README documents a 115200 8N1 serial console and a known "TEST PASSED" firmware.

This is a reference implementation, not yet copied into ASTRA. The source and constraints must be reviewed and version-pinned before integration.

## Integration plan

1. Pin a known PicoRV32 revision and preserve its ISC license notice.
2. Rebuild a clean ASTRA top-level wrapper rather than copying the reference top blindly.
3. Start with a small on-chip BRAM boot image and UART console.
4. Verify actual clock source/frequency and reset polarity against the exact board revision and constraints.
5. Add external SDRAM only after BRAM boot, UART output and memory tests pass.
6. Connect the portable kernel through a freestanding RV32 toolchain and a verified linker script.
7. Add trap entry/return assembly only after checking the selected PicoRV32 configuration and trap semantics.

## Known limitations

- The reference RAM is only 16 KiB; the board has external SDRAM, but that controller is not part of this simple example.
- The sample top exposes UART TX and a trap output; it is not a complete general-purpose SoC.
- Its clock constraints must not be copied without reconciling the clock input with the chosen board clock configuration.
- Do not assume the reference firmware memory map is the final ASTRA memory map.

## Acceptance criteria for first hardware boot

- Synthesis completes for GW2AR-18.
- Timing constraints match the actual input clock.
- UART prints an ASTRA boot banner at a verified baud rate.
- A RAM test passes without corruption.
- FPGA resource usage is recorded.
- No board MMIO addresses are used unless verified from the final top-level RTL.
