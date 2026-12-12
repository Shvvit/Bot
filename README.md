# ASTRA FPGA OS

Experimental bare-metal operating system for the Sipeed Tang Nano 20K (Gowin GW2AR-18 FPGA). The FPGA subsystem is kept separate from the existing YouTube automation work.

## Current milestone: ASTRA-OS 1.0 bring-up (pre-hardware validation)

- Portable freestanding C kernel core and fixed-size cooperative scheduler with two boot tasks: UART shell and heartbeat.
- Caller-owned aligned memory arena allocator.
- RV32 machine-mode trap frame, cause decoding and SparrowRV trap-entry assembly.
- Interactive UART shell: help, info, version, status, mem/memory, led and a seven-location SDRAM diagnostic.
- Bounded UART driver, FPIOA routing and active-low GPIO LED driver.
- Pinned SparrowRV softcore submodule and reference platform memory map.
- Tang Nano 20K board wrapper, pin constraints and 27 MHz timing constraint.
- Host tests on GCC and Clang with UBSan; SparrowRV RTL and board-wrapper compile; RV32 firmware link and full SoC boot simulation in GitHub Actions.

**CI now builds a complete 32 KiB SparrowRV IRAM image.** The 8 KiB boot area contains a reset jump to the application at `0x2000`; the remaining loadable ELF segments are packed at their physical/load addresses. CI applies reproducible SparrowRV RAM, 27 MHz clock and MCCTR timer patches, simulates the initialized reset vector, verifies the custom `mtime` counter advances, boots the full SoC firmware, sends `led 63` and `led 0` through UART RX, and verifies all six active-low LED outputs. It generates a Tang Nano 20K Gowin project descriptor and publishes the ELF, linker map, IRAM hex and project files as an Actions artifact. The open-source Gowin flow now completes synthesis, place-and-route and `.fs` bitstream packing; CI checks the resource budget and 27 MHz timing floor, then publishes the `astra-tang-nano-20k-bitstream` artifact with implementation reports. The latest workflow run passed all four jobs: GCC tests, Clang tests, SparrowRV/SoC simulations (including SDRAM and UART/LED behavior), and Gowin implementation. Full-SoC simulation boots the UART shell, tests all six LEDs and runs the CPU-issued SDRAM diagnostic against a behavioral SDRAM model. These results establish a reproducible build and digital integration, not physical board operation. Programming the board, checking the real UART/LED behavior, validating SDRAM timing margins and passing the SDRAM diagnostic on hardware are mandatory before calling the project ASTRA-OS 1.0. See [the 1.0 release acceptance checklist](fpga/docs/release-1.0-checklist.md).

## Hardware facts and constraints

Tang Nano 20K is an FPGA board, not a microcontroller with a built-in RISC-V CPU. A CPU must be implemented as FPGA logic and connected to memory/peripherals.

The board has onboard SDR SDRAM, QSPI flash, HDMI, a TF-card slot, six active-low LEDs and a BL616 debugger with USB-to-UART. It does **not** have built-in Wi-Fi; network connectivity would require an external supported module/interface and FPGA-side controller logic.

## Layout

- fpga/rtl/ — synthesizable FPGA logic, board wrapper and pinned SparrowRV source.
- fpga/arch/riscv/ — target-specific startup and trap entry.
- fpga/kernel/ — portable kernel sources and shell.
- fpga/platform/sparrowrv/ — UART, FPIOA, GPIO/LED and boot integration.
- fpga/include/astra/ — kernel and platform interfaces.
- fpga/tests/ — host-side tests.
- fpga/tools/ — ELF-to-IRAM packer, SparrowRV patcher and Gowin project generator.
- fpga/gowin/ — generated Gowin project descriptor and implementation settings.
- fpga/docs/ — architecture and bring-up notes.

## Host tests

```sh
make -C fpga clean test
```

Passing host tests, RTL simulation and bitstream generation do not prove physical hardware operation. See fpga/docs/bringup-plan.md and fpga/docs/release-1.0-checklist.md for the remaining acceptance work.
