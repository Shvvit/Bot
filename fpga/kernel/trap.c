#include "astra/trap.h"
astra_trap_action_t astra_trap_dispatch(
    astra_rv32_trap_frame_t *frame,
    astra_trap_handler_fn handler,
    void *context)
{
    if (frame == 0 || handler == 0) return ASTRA_TRAP_FATAL;
    frame->x[0] = 0u;
    return handler(frame, context);
}
