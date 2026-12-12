# ASTRA kernel design — current status

## Implemented and checked in CI

- Portable C kernel core with a fixed eight-slot cooperative round-robin scheduler.
- Caller-owned aligned arena allocator; no malloc/free dependency.
- RV32 machine-mode trap frame, interrupt/exception cause decoding and portable dispatch API.
- SparrowRV trap-entry assembly that saves all integer registers and mepc/mcause/mtval.
- Startup assembly, application linker script and minimal freestanding C runtime.
- Interactive UART shell: help, version, status, task diagnostics, arena memory usage and LED control.
- Bounded UART0 driver, FPIOA UART routing and active-low GPIO LED driver.
- Tang Nano 20K board wrapper, pin constraints and 27 MHz timing constraint.
- HDMI/DVI-compatible 1280×720p60 graphical status desktop, rendered directly from pixel coordinates and a compact 5×7 ROM font without a framebuffer; second PLL, TMDS encoding, OSER10 and TLVDS output buffers. Physical monitor validation is pending.
- Full-SoC RTL simulation of the CPU-issued UART sdram diagnostic against a behavioral SDRAM pin model, including seven locations across banks/rows and the final 8 MiB word.
- Host tests with strict GCC/Clang warnings and undefined-behavior sanitizer.
- SparrowRV RTL/board-wrapper compile, RV32 assembly and freestanding ELF link in GitHub Actions.

## Added in the ASTRA-OS 2.0 preview branch (validation pending)

- UART dashboard (`dashboard` / `monitor`) with runtime counters and heap usage.
- `desktop`/`home` screen combining dashboard, toolbox and quick-start hints; `about` documents current boundaries.\n- `apps` toolbox and numbered launcher (`run 1` through `run 10`); these dispatch built-in shell actions, not independent executable processes.
- Checked 32-bit integer calculator (`calc`) with divide-by-zero and overflow detection.
- Four-entry volatile RAM workspace (`ls`, `write`, `cat`, `rm`), with bounded names/content and explicit non-persistence.
- Live UART monitor (`watch`) refreshed from the runtime counters; `q` returns to the prompt.
- ANSI terminal clear (`clear`) and previous-command recall (`!!`).\n- A dedicated [2.0 preview user guide](2.0-user-guide.md) documents connection settings, commands and limitations.

## What the current build proves

The firmware target produces a freestanding RV32 application ELF and linker map. The ELF is linked for the SparrowRV reference memory map, with application IRAM beginning at 0x00002000 and data SRAM at 0x10000000.

CI now generates a complete 32 KiB readmemh image: word 0 is a direct JAL reset vector to the application entry at 0x2000, and the ELF load segments are placed at their physical load addresses. A reproducible patch enables readmemh initialization in SparrowRV's inferred block RAM. This bypasses the upstream boot/ISP ROM for the first ASTRA bring-up; it is a direct-start image, not a general bootloader. Gowin synthesis must still confirm block-RAM inference and initialization before a bitstream can be trusted.

## Trap and scheduler boundaries

The trap entry is assembled for RV32IM + Zicsr + Zifencei and matches the C frame offsets. The platform trap handler currently fails closed for every trap. Do not enable interrupts until each source has a tested handler and the actual SparrowRV CSR semantics are confirmed on the integrated SoC.

The scheduler is cooperative. Preemptive context switching is deferred until a verified timer interrupt, per-task stacks and context-switch policy are implemented. The live UART monitor refreshes the dashboard from the shell task; it is not a separate graphical display.

## Memory

The arena is a deterministic bump allocator, not a general-purpose reclaiming heap. It is suitable for early boot allocations and fixed-lifetime objects. Reset is safe only when all allocations from that arena are no longer in use.

## SparrowRV target

SparrowRV is pinned as a Git submodule. The reference memory map is documented in sparrowrv-platform.md and exposed in include/astra/platform/sparrowrv_map.h. These addresses are valid only while using the pinned reference SoC unchanged.

## Next milestones

1. Complete the latest exact-commit Gowin build, inspect its .fs artifact, timing/resource report and SHA-256 manifest.
2. Program the board into volatile FPGA SRAM first; verify the UART boot banner, shell prompt, command handling, six LEDs and heartbeat.
3. Run the seven-location SDRAM diagnostic repeatedly on the physical board, then perform sustained address/data-pattern testing and review SDRAM timing margins.
4. Record board revision, programmer version, source commit, bitstream hash and serial test output.
5. Tag ASTRA-OS 1.0 only after every mandatory item in release-1.0-checklist.md has physical evidence.

Preemptive timer interrupts, interactive HDMI desktop telemetry, persistent filesystem and bot-link networking remain future work beyond this 2.0 preview.
