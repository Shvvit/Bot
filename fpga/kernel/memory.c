#include "astra/memory.h"
#include <stdint.h>
static int astra_is_power_of_two(size_t value)
{
    return value != 0u && (value & (value - 1u)) == 0u;
}
int astra_arena_init(astra_arena_t *arena, void *memory, size_t capacity)
{
    if (arena == 0 || memory == 0 || capacity == 0u) return -1;
    arena->base = (uint8_t *)memory;
    arena->capacity = capacity;
    arena->used = 0u;
    return 0;
}
void *astra_arena_alloc(astra_arena_t *arena, size_t size, size_t alignment)
{
    uintptr_t base_address, current_address, aligned_address;
    size_t padding, offset;
    if (arena == 0 || arena->base == 0 || size == 0u ||
        !astra_is_power_of_two(alignment)) return 0;
    if (arena->used > arena->capacity) return 0;
    base_address = (uintptr_t)arena->base;
    if (arena->used > (size_t)(UINTPTR_MAX - base_address)) return 0;
    current_address = base_address + (uintptr_t)arena->used;
    if (current_address > UINTPTR_MAX - (uintptr_t)(alignment - 1u)) return 0;
    aligned_address = (current_address + (uintptr_t)(alignment - 1u)) &
                      ~((uintptr_t)alignment - 1u);
    padding = (size_t)(aligned_address - current_address);
    if (padding > arena->capacity - arena->used) return 0;
    offset = arena->used + padding;
    if (size > arena->capacity - offset) return 0;
    arena->used = offset + size;
    return (void *)aligned_address;
}
void astra_arena_reset(astra_arena_t *arena)
{
    if (arena != 0) arena->used = 0u;
}
size_t astra_arena_available(const astra_arena_t *arena)
{
    if (arena == 0 || arena->used > arena->capacity) return 0u;
    return arena->capacity - arena->used;
}
