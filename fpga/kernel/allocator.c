#include "astra/allocator.h"

static int astra_is_power_of_two(size_t value)
{
    return value != 0u && (value & (value - 1u)) == 0u;
}

void astra_arena_init(astra_arena_t *arena, void *memory, size_t capacity)
{
    if (arena == 0) return;
    arena->base = (uint8_t *)memory;
    arena->capacity = memory != 0 ? capacity : 0u;
    arena->used = 0u;
}

void *astra_arena_alloc(astra_arena_t *arena, size_t size, size_t alignment)
{
    uintptr_t current;
    uintptr_t aligned;
    size_t padding;
    size_t remaining;

    if (arena == 0 || arena->base == 0 || size == 0u) return 0;
    if (!astra_is_power_of_two(alignment)) return 0;
    if (arena->used > arena->capacity) return 0;

    current = (uintptr_t)(arena->base + arena->used);
    aligned = (current + (uintptr_t)(alignment - 1u)) &
              ~((uintptr_t)alignment - 1u);
    if (aligned < current) return 0;

    padding = (size_t)(aligned - current);
    remaining = arena->capacity - arena->used;
    if (padding > remaining) return 0;
    remaining -= padding;
    if (size > remaining) return 0;

    arena->used += padding + size;
    return (void *)aligned;
}

size_t astra_arena_remaining(const astra_arena_t *arena)
{
    if (arena == 0 || arena->used > arena->capacity) return 0u;
    return arena->capacity - arena->used;
}

int astra_arena_reset(astra_arena_t *arena)
{
    if (arena == 0 || arena->base == 0) return -1;
    arena->used = 0u;
    return 0;
}
