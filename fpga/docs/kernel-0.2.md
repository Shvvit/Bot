# ASTRA Kernel 0.2 — memory and trap foundations

## Memory arena

The kernel uses a fixed-capacity bump allocator in `memory.c`:
- no heap or libc dependency;
- power-of-two alignment validation;
- zero-size and out-of-space allocations fail with null;
- available-capacity query and whole-arena reset;
- intended for early boot allocations and fixed-lifetime subsystems.

There is deliberately no individual free operation. A later slab allocator can serve long-lived objects after task and driver lifetime rules are defined.

## RISC-V trap dispatch

`astra_rv32_trap_frame_t` and `astra_trap_dispatch` define a host-testable software contract. They are not yet a hardware trap-entry implementation. Assembly entry/exit code must be added only after the selected softcore, privilege mode, reset vector, interrupt wiring and ABI are verified.

## Scheduler status

The current scheduler is cooperative. Preemptive context switching is deferred until a real timer interrupt, per-task stacks and a verified assembly save/restore path exist.

## Validation

Run `make -C fpga clean test`. Host tests validate scheduler behavior, allocator alignment/bounds/reset, and trap dispatch. Passing host tests do not prove FPGA synthesis or hardware boot.
