#ifndef ASTRA_TRAP_H
#define ASTRA_TRAP_H
#include <stdint.h>
#define ASTRA_MCAUSE_INTERRUPT_MASK 0x80000000u
#define ASTRA_MCAUSE_CODE_MASK      0x7fffffffu
typedef struct {
    uint32_t x[32];
    uint32_t mepc;
    uint32_t mcause;
    uint32_t mtval;
} astra_rv32_trap_frame_t;
typedef enum { ASTRA_TRAP_RESUME = 0, ASTRA_TRAP_FATAL = 1 } astra_trap_action_t;
typedef enum {
    ASTRA_EXC_INSTRUCTION_MISALIGNED = 0u,
    ASTRA_EXC_ILLEGAL_INSTRUCTION = 2u,
    ASTRA_EXC_BREAKPOINT = 3u,
    ASTRA_EXC_LOAD_ACCESS_FAULT = 5u,
    ASTRA_EXC_STORE_ACCESS_FAULT = 7u,
    ASTRA_EXC_ECALL_M_MODE = 11u
} astra_rv32_exception_t;
typedef enum {
    ASTRA_IRQ_MACHINE_SOFTWARE = 3u,
    ASTRA_IRQ_MACHINE_TIMER = 7u,
    ASTRA_IRQ_MACHINE_EXTERNAL = 11u
} astra_rv32_interrupt_t;
typedef astra_trap_action_t (*astra_trap_handler_fn)(
    astra_rv32_trap_frame_t *frame, void *context);
astra_trap_action_t astra_trap_dispatch(
    astra_rv32_trap_frame_t *frame,
    astra_trap_handler_fn handler,
    void *context);
/* Implement this function in the platform/kernel integration before enabling traps. */
astra_trap_action_t astra_rv32_trap_handler(astra_rv32_trap_frame_t *frame);
int astra_trap_is_interrupt(const astra_rv32_trap_frame_t *frame);
uint32_t astra_trap_cause_code(const astra_rv32_trap_frame_t *frame);
#endif
