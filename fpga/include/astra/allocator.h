#ifndef ASTRA_ALLOCATOR_H
#define ASTRA_ALLOCATOR_H

#include <stddef.h>
#include <stdint.h>

typedef struct {
    uint8_t *base;
    size_t capacity;
    size_t used;
} astra_arena_t;

void astra_arena_init(astra_arena_t *arena, void *memory, size_t capacity);
void *astra_arena_alloc(astra_arena_t *arena, size_t size, size_t alignment);
size_t astra_arena_remaining(const astra_arena_t *arena);
int astra_arena_reset(astra_arena_t *arena);

#endif
