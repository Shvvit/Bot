# ASTRA kernel design — current status

## Implemented and host-tested

- Portable C kernel core with a fixed eight-slot cooperative round-robin scheduler.
- Caller-owned aligned arena allocator; no malloc/free dependency.
- RV32 machine-mode trap frame, interrupt/exception cause decoding and portable dispatch API.
- SparrowRV trap-entry assembly that saves all integer registers and mepc/mcause/mtval.
- Minimal command shell: help, version, status, memory and led.
- Host tests with strict GCC/Clang warnings and undefined-behavior sanitizer.
- SparrowRV RTL compile smoke test and RV32 assembly cross-assembly in GitHub Actions.

## Architecture boundaries

The kernel C core and shell are host-testable. The trap entry is assembled for RV32IM + Zicsr + Zifencei and matches the C frame offsets. This does not yet prove that the complete SparrowRV system boots or that the trap handler is installed in mtvec on hardware.

The platform must provide astra_rv32_trap_handler(frame). It must return ASTRA_TRAP_RESUME only after safely handling the trap and updating frame->mepc where required. Returning ASTRA_TRAP_FATAL enters a permanent fatal loop.

The scheduler is cooperative. Preemptive context switching is deferred until a verified timer interrupt, per-task stacks and context-switch policy are implemented.

## Memory

The arena is a deterministic bump allocator, not a general-purpose reclaiming heap. It is suitable for early boot allocations and fixed-lifetime objects. Reset is safe only when all allocations from that arena are no longer in use.

## SparrowRV target

SparrowRV is pinned as a Git submodule. The reference memory map is documented in sparrowrv-platform.md and exposed in include/astra/platform/sparrowrv_map.h. These addresses are valid only while using the pinned reference SoC unchanged.

## Next milestones

1. Build an ASTRA startup path and linker script for the verified SparrowRV reset/IRAM/SRAM layout.
2. Install mtvec and implement a conservative exception handler.
3. Bring up UART0 and print an ASTRA boot banner.
4. Run a RAM test and a cooperative scheduler heartbeat.
5. Connect verified GPIO/LED control.
6. Only then add timer preemption, microSD storage and bot-link protocol.
