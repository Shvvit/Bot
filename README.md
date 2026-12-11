# ASTRA FPGA OS

Experimental bare-metal operating system for the Sipeed Tang Nano 20K (GW2AR-18 FPGA).

This repository is the home of the ASTRA FPGA computer project. The FPGA subsystem is kept separate from the existing YouTube automation work.

## Current milestone

**Milestone 0 — kernel foundation (host-testable):**
- portable freestanding C kernel core;
- explicit platform/HAL boundary (no guessed board addresses);
- cooperative task scheduler foundation;
- panic and console interfaces;
- linker/startup placeholders for the eventual RISC-V softcore;
- host-side tests and CI.

## Hardware facts and constraints

Tang Nano 20K is an FPGA board, not a microcontroller with a built-in RISC-V CPU. A CPU such as PicoRV32 or SERV must first be implemented as FPGA logic and connected to memory/peripherals. Board-specific SDRAM, UART, clock and reset wiring must be verified against the official schematic/examples before enabling hardware access.

The board does **not** have built-in Wi-Fi. Network connectivity would require an external supported module/interface and FPGA-side controller logic.

## Repository layout

- `fpga/rtl/` — synthesizable FPGA logic.
- `fpga/kernel/` — freestanding kernel sources.
- `fpga/include/` — shared interfaces and platform definitions.
- `fpga/tests/` — host-side tests.
- `fpga/docs/` — architecture and bring-up notes.

## Build status

The kernel is currently a portable foundation and is not yet a bootable image for the board. Hardware boot is gated on selecting and integrating a softcore CPU, verified memory map, clock/reset and UART implementation.
