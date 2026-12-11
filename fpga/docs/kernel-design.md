# ASTRA kernel design — milestone 0

## Scope

The first kernel milestone is deliberately portable and host-testable. It does not claim to boot on the FPGA yet. Hardware-specific addresses and register layouts must come from the Tang Nano 20K schematic and the selected softcore's integration.

## Execution model

- RV32I softcore planned; CPU implementation/integration is a separate hardware milestone.
- Freestanding C kernel core with no heap and no libc dependency.
- Cooperative state-machine tasks: each task runs one bounded step and returns.
- Fixed maximum of eight task slots; no dynamic allocation.
- Platform operations are injected through `astra_console_ops_t`.
- Timer tick is driven by a future verified machine-timer interrupt or polling source.

## Why cooperative first?

A preemptive scheduler requires a verified timer interrupt, trap entry, context-save assembly, per-task stacks and ABI-specific startup. Those are not yet present. The cooperative scheduler gives us deterministic, testable task dispatch without pretending those hardware pieces already exist.

## Planned next milestones

1. Add RV32I startup/trap code and linker script after selecting the softcore.
2. Integrate a verified clock/reset, RAM and UART map for Tang Nano 20K.
3. Add interrupt controller and preemptive context switching.
4. Add command shell, SD block driver and filesystem.
5. Add a framed UART protocol for the external ASTRA bot controller.

## Safety and correctness invariants

- No unverified MMIO addresses.
- No dynamic allocation in the initial kernel.
- Every task step must return; long work must be split across calls.
- Task IDs are bounded and checked.
- Host tests run on every relevant push and pull request.
