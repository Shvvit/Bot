#ifndef ASTRA_MEMORY_H
#define ASTRA_MEMORY_H
#include <stddef.h>
#include <stdint.h>
typedef struct { uint8_t *base; size_t capacity; size_t used; } astra_arena_t;
int astra_arena_init(astra_arena_t *arena, void *memory, size_t capacity);
void *astra_arena_alloc(astra_arena_t *arena, size_t size, size_t alignment);
void astra_arena_reset(astra_arena_t *arena);
size_t astra_arena_available(const astra_arena_t *arena);
#endif
