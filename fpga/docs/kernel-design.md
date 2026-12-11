# ASTRA kernel design — milestone 0.2

## Current implementation

- Portable C kernel core with a fixed eight-slot cooperative scheduler.
- Caller-owned aligned arena allocator; no heap, malloc or free dependency.
- RV32 machine-mode trap snapshot and portable dispatch boundary.
- Host-side unit tests with strict compiler warnings.

## Important architecture boundary

The trap frame and dispatcher are architecture-facing interfaces only. They are NOT an installed RISC-V trap vector: entry assembly, register save/restore, mtvec setup, interrupt enable policy and mret must be implemented for the exact selected softcore and ABI.

The arena is a small deterministic region allocator, not a general-purpose reclaiming heap. It is suitable for early boot allocations and fixed-lifetime objects. Reset is only safe when all allocations from that arena are no longer in use.

## Hardware integration gate

Before enabling FPGA MMIO, verify the chosen softcore, clock/reset, RAM controller, memory map, UART pins and interrupt/timer source against the official board files. Never infer register addresses from another board or CPU.

## Next milestones

1. Select and integrate a small RV32 softcore.
2. Add target-specific startup, linker script and trap entry/return assembly.
3. Connect a verified timer interrupt and introduce preemptive scheduling only after context switching is tested.
4. Add UART console and command shell.
5. Add SD block I/O and a filesystem.
6. Add a framed, checksummed bot-link protocol.
