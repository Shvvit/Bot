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

`astra_rv32_trap_frame_t` and `astra_trap_dispatch` define the software trap-frame contract. A first-draft machine-mode entry routine exists in `arch/riscv/trap_entry.S`; CI cross-assembles it for RV32IMZicsr. The current RTL boot simulation does not deliberately trigger a trap and does not prove save/restore correctness on silicon. Keep interrupts disabled until the selected core's CSR behavior, trap causes, interrupt wiring and ABI have been validated end-to-end.

## Scheduler status

The scheduler is cooperative. The boot image creates two bounded tasks: a UART shell task and an LED heartbeat task. The heartbeat polls SparrowRV's custom `mtime` CSR; `mcctr[2]` enables the counter. This is not a standard RISC-V timer interface and does not use interrupts. Preemptive context switching remains deferred until a real interrupt path, per-task stacks and a verified assembly save/restore path exist. A manual `led` command overrides the heartbeat; `led auto` re-enables it.

## Validation

Run `make -C fpga clean test`. Host tests validate scheduler behavior, allocator alignment/bounds/reset, and trap dispatch. Passing host tests do not prove FPGA synthesis or hardware boot.

## SparrowRV integration patch

The pinned SparrowRV revision declared the machine control CSR `mcctr` and used bit 2 to advance `mtime`, but placed the `CSR_MCCTR` write case inside the optional `SM3_ACCL` preprocessor guard. With SM3 disabled, firmware could not enable the clock counter. The reproducible preparation script now moves only that case outside the guard and leaves the SM3-specific CSR guarded. Its unit test checks that the transformation is idempotent.

## CI validation

GitHub Actions run [#176](https://github.com/Shvvit/Bot/actions/runs/48888346019) passed:
- GCC and Clang host suites, including UBSan;
- ELF-to-IRAM packer and Tang Nano 20K pin/clock contract checks;
- SparrowRV IRAM initialization and complete SoC/top-level RTL compilation;
- firmware boot simulation, UART shell input, `led 63` and `led 0` output checks;
- RV32 machine-mode trap-entry assembly and firmware artifact upload.

This is an RTL simulation result, not a Gowin place-and-route result or a physical-board boot.

## External SDRAM diagnostic

The UART shell's sdram command now runs from the real SparrowRV CPU in the full-SoC boot test. It writes and reads seven distinct patterns through the CPU load/store path, AXI slave 3, the byte-serializing bridge, the SDRAM controller and a behavioral SDRAM pin model. CI checks the UART PASS response. This establishes digital integration, not physical board reliability; the same command must pass on the programmed Tang Nano 20K before SDRAM can be promoted to general kernel memory.
