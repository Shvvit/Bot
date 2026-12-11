#ifndef ASTRA_TRAP_H
#define ASTRA_TRAP_H
#include <stdint.h>
typedef struct {
    uint32_t x[32];
    uint32_t mepc;
    uint32_t mcause;
    uint32_t mtval;
} astra_rv32_trap_frame_t;
typedef enum { ASTRA_TRAP_RESUME = 0, ASTRA_TRAP_FATAL = 1 } astra_trap_action_t;
typedef astra_trap_action_t (*astra_trap_handler_fn)(
    astra_rv32_trap_frame_t *frame, void *context);
astra_trap_action_t astra_trap_dispatch(
    astra_rv32_trap_frame_t *frame,
    astra_trap_handler_fn handler,
    void *context);
#endif
