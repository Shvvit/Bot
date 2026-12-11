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
- Host tests with strict GCC/Clang warnings and undefined-behavior sanitizer.
- SparrowRV RTL/board-wrapper compile, RV32 assembly and freestanding ELF link in GitHub Actions.

## What the current build proves

The firmware target produces a freestanding RV32 application ELF and linker map. The ELF is linked for the SparrowRV reference memory map, with application IRAM beginning at 0x00002000 and data SRAM at 0x10000000.

This is not yet a bitstream or a complete bootable board image. SparrowRV's IRAM RTL expects a generated initialization image with its boot/ISP area. ASTRA still needs to generate that image, assemble the Gowin project, synthesize/place-and-route, and test the physical board.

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
5. Add a RAM self-test and at least two bounded scheduler tasks.
6. Only then add timer preemption, microSD storage and bot-link protocol.
