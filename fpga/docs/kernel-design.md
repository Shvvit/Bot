# ASTRA kernel design — current status

## Implemented and checked in CI

- Portable C kernel core with a fixed eight-slot cooperative round-robin scheduler.
- Caller-owned aligned arena allocator; no malloc/free dependency.
- RV32 machine-mode trap frame, interrupt/exception cause decoding and portable dispatch API.
- SparrowRV trap-entry assembly that saves all integer registers and mepc/mcause/mtval.
- Startup assembly, application linker script and minimal freestanding C runtime.
- Interactive UART shell: help, version, status, memory and led.
- Bounded UART0 driver, FPIOA UART routing and active-low GPIO LED driver.
- Tang Nano 20K board wrapper, pin constraints and 27 MHz timing constraint.
- Full-SoC RTL simulation of the CPU-issued UART sdram diagnostic against a behavioral SDRAM pin model, including seven locations across banks/rows and the final 8 MiB word.
- Host tests with strict GCC/Clang warnings and undefined-behavior sanitizer.
- SparrowRV RTL/board-wrapper compile, RV32 assembly and freestanding ELF link in GitHub Actions.

## What the current build proves

The firmware target produces a freestanding RV32 application ELF and linker map. The ELF is linked for the SparrowRV reference memory map, with application IRAM beginning at 0x00002000 and data SRAM at 0x10000000.

CI now generates a complete 32 KiB readmemh image: word 0 is a direct JAL reset vector to the application entry at 0x2000, and the ELF load segments are placed at their physical load addresses. A reproducible patch enables readmemh initialization in SparrowRV's inferred block RAM. This bypasses the upstream boot/ISP ROM for the first ASTRA bring-up; it is a direct-start image, not a general bootloader. Gowin synthesis must still confirm block-RAM inference and initialization before a bitstream can be trusted.

## Trap and scheduler boundaries

The trap entry is assembled for RV32IM + Zicsr + Zifencei and matches the C frame offsets. The platform trap handler currently fails closed for every trap. Do not enable interrupts until each source has a tested handler and the actual SparrowRV CSR semantics are confirmed on the integrated SoC.

The scheduler is cooperative. Preemptive context switching is deferred until a verified timer interrupt, per-task stacks and context-switch policy are implemented.

## Memory

The arena is a deterministic bump allocator, not a general-purpose reclaiming heap. It is suitable for early boot allocations and fixed-lifetime objects. Reset is safe only when all allocations from that arena are no longer in use.

## SparrowRV target

SparrowRV is pinned as a Git submodule. The reference memory map is documented in sparrowrv-platform.md and exposed in include/astra/platform/sparrowrv_map.h. These addresses are valid only while using the pinned reference SoC unchanged.

## Next milestones

1. Reproduce the SparrowRV boot/ISP image and combine it with the ASTRA application in the IRAM initialization file.
2. Create the complete Gowin project, then synthesize and place-and-route against the 27 MHz board timing constraint.
3. Simulate reset, UART TX/RX, GPIO LED mapping and shell input.
4. Program the board and verify the boot banner, interactive shell and six LEDs physically.
5. Run the existing seven-location sdram diagnostic on the physical board and review SDRAM timing margins.
6. Complete release packaging, versioning and reproducible artifact checks.
7. Only then add timer preemption, microSD storage and bot-link protocol.
