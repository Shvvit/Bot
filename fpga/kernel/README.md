# ASTRA kernel

This directory contains the portable kernel core.

## Current status

The current code is a **host-testable cooperative kernel foundation**, not yet a board-bootable kernel. It intentionally avoids hard-coded memory-mapped I/O addresses until the softcore and Tang Nano 20K peripheral map are verified.

## API

- `astra_kernel_init`: initialize fixed kernel state and platform callbacks.
- `astra_task_create`: register a cooperative task step.
- `astra_task_set_state`: ready/block/remove a task.
- `astra_kernel_schedule_once`: execute at most one ready task step.
- `astra_kernel_tick`: increment the system tick counter.
- `astra_kernel_panic`: report a fatal error and request an LED fault pattern.

Task callbacks must be short and return promptly. Long-running work must be split into multiple steps. This avoids blocking the scheduler.

## Next

Add the RV32I startup/trap path, linker script, real timer source and UART driver only after the selected softcore integration and board memory map are confirmed.
