# ASTRA FPGA OS

Experimental bare-metal operating system for the Sipeed Tang Nano 20K (Gowin GW2AR-18 FPGA). The FPGA subsystem is kept separate from the existing YouTube automation work.

## Current milestone: Kernel 0.2 foundations

- Portable freestanding C kernel core and fixed-size cooperative scheduler.
- Caller-owned aligned memory arena allocator.
- RV32 machine-mode trap frame, cause decoding and SparrowRV trap-entry assembly.
- Minimal command shell: help, version, status, memory and led.
- Pinned SparrowRV softcore submodule and reference platform memory map.
- Host tests on GCC and Clang with UBSan; SparrowRV RTL compile and RV32 assembly cross-assembly in GitHub Actions.

**Not yet bootable on hardware.** Startup/linker integration, verified board clock/reset/pin constraints, UART driver, final SoC wrapper, bitstream build and physical-board testing remain.

## Hardware facts and constraints

Tang Nano 20K is an FPGA board, not a microcontroller with a built-in RISC-V CPU. A CPU must be implemented as FPGA logic and connected to memory/peripherals.

The board has onboard SDR SDRAM, QSPI flash, HDMI, a TF-card slot and a BL616 debugger. It does **not** have built-in Wi-Fi; network connectivity would require an external supported module/interface and FPGA-side controller logic.

## Layout

- fpga/rtl/ — synthesizable FPGA logic and pinned SparrowRV source.
- fpga/arch/riscv/ — target-specific trap entry.
- fpga/kernel/ — portable kernel sources and shell.
- fpga/include/astra/ — kernel and platform interfaces.
- fpga/tests/ — host-side tests.
- fpga/docs/ — architecture and bring-up notes.

## Host tests

```sh
make -C fpga clean test
```

Passing host tests and RTL compilation do not prove synthesis or hardware boot. See fpga/docs/bringup-plan.md for the hardware acceptance checklist.
