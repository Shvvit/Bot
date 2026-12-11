# SparrowRV RV32 architecture adapter

The trap entry is written for SparrowRV machine mode and must be installed in mtvec by the eventual startup code.

The assembly saves all 32 integer register slots and the three CSR values represented by astra_rv32_trap_frame_t. Its 144-byte stack frame preserves the 16-byte RV32 ABI stack alignment. It calls a platform-provided astra_rv32_trap_handler(frame) function:

- return ASTRA_TRAP_RESUME (0) after handling and updating frame->mepc as needed;
- return ASTRA_TRAP_FATAL (non-zero) to enter the permanent fatal loop.

The C declaration is in include/astra/trap.h. The handler implementation is intentionally not provided yet: the kernel must decide how to handle each synchronous exception and interrupt source before enabling interrupts.

Do not enable machine interrupts until startup has initialized a valid stack, installed mtvec, and configured the actual SparrowRV timer/interrupt sources.
