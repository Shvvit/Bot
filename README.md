# ASTRA FPGA OS

Experimental bare-metal operating system for the Sipeed Tang Nano 20K (GW2AR-18 FPGA).

The FPGA subsystem is kept separate from the existing YouTube automation work.

## Current milestone: Kernel 0.2 foundations

- Portable freestanding C kernel core.
- Fixed-size cooperative round-robin scheduler.
- Caller-owned aligned arena allocator (no malloc/free dependency).
- RV32 machine-mode trap-frame interface and portable dispatcher.\n- Minimal command shell: help, version, status, memory and led.
- Host unit tests and GCC/Clang CI with undefined-behavior checks.

**Not yet bootable on hardware.** A RISC-V softcore, target startup/trap assembly, linker script, verified memory map and board drivers are still required.

## Hardware facts and constraints

Tang Nano 20K is an FPGA board, not a microcontroller with a built-in RISC-V CPU. A CPU such as PicoRV32 must first be implemented as FPGA logic and connected to memory/peripherals. Board-specific SDRAM, UART, clock and reset wiring must be verified against the official schematic/examples before enabling hardware access.

The board does **not** have built-in Wi-Fi. Network connectivity would require an external supported module/interface and FPGA-side controller logic.

## Layout

- `fpga/rtl/` — synthesizable FPGA logic.
- `fpga/kernel/` — portable kernel sources.
- `fpga/include/astra/` — public kernel interfaces.
- `fpga/tests/` — host-side tests.
- `fpga/docs/` — architecture and bring-up notes.

## Build host tests

```sh
make -C fpga clean test
```

The current kernel core is host-testable. Hardware boot is gated on selecting and integrating a softcore CPU and verifying its complete platform configuration.
