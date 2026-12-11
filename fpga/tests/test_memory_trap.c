#include "astra/memory.h"
#include "astra/trap.h"
#include "astra/platform/sparrowrv_map.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
static astra_trap_action_t resume_handler(
    astra_rv32_trap_frame_t *frame, void *context)
{
    unsigned *calls = (unsigned *)context;
    ++(*calls);
    frame->mepc += 4u;
    return ASTRA_TRAP_RESUME;
}
int main(void)
{
    _Alignas(16) uint8_t storage[128];
    astra_arena_t arena;
    void *a, *b;
    astra_rv32_trap_frame_t frame = {{0}, 0x100u, 2u, 0u};
    unsigned calls = 0u;
    assert(ASTRA_SPARROWRV_IRAM_BASE == 0x00000000u);
    assert(ASTRA_SPARROWRV_IRAM_SIZE == 32768u);
    assert(ASTRA_SPARROWRV_SRAM_BASE == 0x10000000u);
    assert(ASTRA_SPARROWRV_SRAM_SIZE == 16384u);
    assert(ASTRA_SPARROWRV_UART0_BASE == 0x20000000u);
    assert(ASTRA_SPARROWRV_GPIO_BASE == 0x20000400u);
    assert(astra_arena_init(&arena, storage, sizeof(storage)) == 0);
    assert(astra_arena_available(&arena) == sizeof(storage));
    a = astra_arena_alloc(&arena, 7u, 8u);
    b = astra_arena_alloc(&arena, 16u, 16u);
    assert(a != 0 && b != 0);
    assert(((uintptr_t)a & 7u) == 0u);
    assert(((uintptr_t)b & 15u) == 0u);
    assert(astra_arena_alloc(&arena, 4096u, 8u) == 0);
    assert(astra_arena_alloc(&arena, 1u, 3u) == 0);
    assert(astra_arena_alloc(&arena, 0u, 8u) == 0);
    astra_arena_reset(&arena);
    assert(arena.used == 0u);
    assert(astra_arena_available(&arena) == sizeof(storage));
    frame.x[0] = 99u;
    assert(astra_trap_dispatch(&frame, resume_handler, &calls) == ASTRA_TRAP_RESUME);
    assert(frame.x[0] == 0u);
    assert(frame.mepc == 0x104u);
    assert(calls == 1u);
    assert(astra_trap_dispatch(&frame, 0, &calls) == ASTRA_TRAP_FATAL);
    assert(astra_rv32_trap_handler(&frame) == ASTRA_TRAP_FATAL);
    puts("ASTRA memory/trap tests: PASS");
    return 0;
}
