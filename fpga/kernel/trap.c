#include "astra/trap.h"
#include <stddef.h>

_Static_assert(sizeof(uint32_t) == 4u, "ASTRA requires 32-bit uint32_t");
_Static_assert(offsetof(astra_rv32_trap_frame_t, mepc) == 128u, "trap frame mepc offset mismatch");
_Static_assert(offsetof(astra_rv32_trap_frame_t, mcause) == 132u, "trap frame mcause offset mismatch");
_Static_assert(offsetof(astra_rv32_trap_frame_t, mtval) == 136u, "trap frame mtval offset mismatch");
astra_trap_action_t astra_trap_dispatch(
    astra_rv32_trap_frame_t *frame,
    astra_trap_handler_fn handler,
    void *context)
{
    if (frame == 0 || handler == 0) return ASTRA_TRAP_FATAL;
    frame->x[0] = 0u;
    return handler(frame, context);
}
int astra_trap_is_interrupt(const astra_rv32_trap_frame_t *frame)
{
    return frame != 0 &&
           (frame->mcause & ASTRA_MCAUSE_INTERRUPT_MASK) != 0u;
}
uint32_t astra_trap_cause_code(const astra_rv32_trap_frame_t *frame)
{
    if (frame == 0) return ASTRA_MCAUSE_CODE_MASK;
    return frame->mcause & ASTRA_MCAUSE_CODE_MASK;
}
