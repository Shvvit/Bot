# ASTRA-OS 1.0 release acceptance checklist

This is the first-board bring-up release, not a general-purpose desktop OS. A release candidate is not 1.0 until every mandatory item below is checked with evidence.

## Source and build

- [x] Pin SparrowRV RTL revision and document the board/CPU memory map.
- [x] Keep the build reproducible from the repository and generate the Gowin project descriptor in CI.
- [x] Build freestanding RV32 firmware and a complete initialized IRAM image.
- [x] Run GCC and Clang host tests with strict warnings and sanitizers.
- [x] Compile the integrated SparrowRV SoC and Tang Nano 20K top-level in CI.
- [x] Complete Gowin synthesis/place/route/pack in CI and publish the .fs bitstream plus timing/resource reports.
- [x] Generate an artifact manifest with source commit, tool versions, UTC build time and SHA-256 checksums for the bitstream and IRAM image.
- [ ] Archive the exact source commit, tool versions, bitstream SHA-256 and release notes with the physical-board acceptance evidence.

## Simulated firmware and peripherals

- [x] Reset/startup and UART boot banner simulation.
- [x] Interactive UART shell command simulation.
- [x] All six active-low LEDs tested through the CPU and GPIO peripheral.
- [x] Cooperative shell and heartbeat tasks boot and run in RTL simulation.
- [x] SDRAM initialization, refresh and controller pin-level read/write simulation.
- [x] AXI-to-SDRAM bridge full-word, byte-strobe, address-boundary and out-of-range simulation.
- [x] CPU-issued seven-location SDRAM diagnostic against the behavioral SDRAM model.
- [x] Verify leading/trailing whitespace, malformed shell commands and numeric overflow in host tests.
- [x] Verify overlong UART lines are discarded whole and the shell remains responsive in integrated SoC simulation.
- [x] Inspect the pinned UART RTL: it has no framing/parity/overrun status flags; document this hardware limitation for 1.0 rather than claiming unsupported error reporting.

## Physical board acceptance — mandatory

- [x] Add a cross-platform programmer script that defaults to volatile SRAM and requires explicit --flash for persistent configuration.
- [ ] Program the exact release .fs on a Tang Nano 20K using volatile SRAM first.
- [ ] Confirm stable boot banner and shell prompt over USB UART at 115200 baud.
- [ ] Run help, info, status, mem, led 63, led 0, and led auto.
- [ ] Observe all six LEDs and heartbeat on the physical board.
- [ ] Run sdram; all seven locations must pass repeatedly, including cold boot.
- [ ] Perform a sustained SDRAM stress test with address, walking-bit, alternating and pseudo-random patterns.
- [ ] Review the SDRAM clock phase, pin timing, constraints and board-level margins against the actual SDRAM datasheet.
- [ ] Confirm reset recovery and repeatable boot after power cycling.
- [ ] Only after volatile SRAM validation, program QSPI flash and confirm automatic ASTRA boot after complete power removal and reconnection.

## Scope boundaries

- No Wi-Fi is built into the Tang Nano 20K; networking requires an external module.
- The kernel heap remains in the verified 16 KiB on-chip SRAM until physical SDRAM acceptance is complete.
- Cooperative scheduling only; no preemptive timer interrupts until the interrupt and context-switch path is verified.
- HDMI, microSD filesystem, network/bot protocol and multi-user features are not required for this first 1.0 board release.
