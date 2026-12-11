#ifndef ASTRA_HEARTBEAT_H
#define ASTRA_HEARTBEAT_H
#include <stdint.h>

typedef struct {
    uint32_t last_transition;
    uint32_t interval;
    uint32_t on_mask;
    uint32_t phase;
} astra_heartbeat_t;

/* A wrap-safe cooperative heartbeat; poll returns 1 only when LEDs change. */
int astra_heartbeat_init(astra_heartbeat_t *heartbeat, uint32_t now,
                         uint32_t interval, uint32_t on_mask);
int astra_heartbeat_poll(astra_heartbeat_t *heartbeat, uint32_t now,
                         uint32_t *led_mask);

#endif
