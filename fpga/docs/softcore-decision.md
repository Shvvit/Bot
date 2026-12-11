# ASTRA softcore decision: SparrowRV

## Primary target

Use SparrowRV as the first ASTRA CPU target on Tang Nano 20K.

Why this core:
- Sipeed's Tang Nano 20K examples repository includes SparrowRV as a RISC-V core submodule.
- SparrowRV documents RV32I + M + Zicsr + Zifencei, machine-mode-only operation and a fixed-entry interrupt path.
- Its RTL includes CSR and trap modules, an AXI4-Lite fabric, and a C BSP/linker script.
- Its upstream repository is MIT-licensed.

Pinned source:
- Repository: https://github.com/xiaowuzxc/SparrowRV
- Pinned commit: 2b74868f0e0f5ec80b7b6dbcf1d502c0e8b5dff0
- License: MIT (retain the upstream license notice when vendoring or modifying source).
- The same core is referenced by Sipeed's Tang Nano 20K examples through a Gitee submodule.

## Why not PicoRV32 as the first target?

Sipeed also provides a small PicoRV32 demo with a simple UART and a 16 KiB block RAM. It is a useful fallback for a minimal hello-world bring-up. However, the current ASTRA trap interface models standard machine-mode CSRs (mepc, mcause and mtval), so SparrowRV's documented Zicsr and machine-mode interrupt architecture is a closer match.

PicoRV32 remains a fallback if SparrowRV's SoC integration or timing proves unsuitable.

## Risk and verification notes

The SparrowRV project describes itself as in development. Its own progress notes mark CSR, bus and interrupt logic as still being debugged, and JTAG debugging as having a known bug. Its peripheral subsystem is incomplete. Therefore:
- pin the exact source revision;
- run RTL compile/simulation before any hardware programming;
- review reset, trap, timer and external interrupt behavior;
- do not assume every standard CSR or interrupt mode is implemented correctly;
- do not assume the reference SoC's bus map is the final ASTRA map.

## Integration plan

1. Keep the CPU as a pinned submodule; do not silently track a moving branch.
2. Build an ASTRA wrapper around the smallest verified SparrowRV SoC configuration.
3. Verify clock, reset polarity and physical pin constraints against the exact Tang Nano 20K board revision.
4. Start with on-chip instruction/data RAM and UART output.
5. Verify a boot banner and a memory test before enabling external SDRAM.
6. Connect the portable kernel using a reviewed RV32 toolchain, startup code and linker script.
7. Implement trap entry/return assembly against the actual SparrowRV CSR/trap semantics.
8. Add timer-driven preemption only after timer IRQ and context save/restore are verified.

## First hardware acceptance criteria

- RTL compiles and a reset/boot simulation passes.
- Synthesis completes for GW2AR-18.
- Timing constraints match the actual selected clock.
- UART prints an ASTRA boot banner at a measured baud rate.
- RAM test passes.
- Resource use and timing slack are recorded.
- No unverified MMIO addresses or guessed pin assignments are used.
