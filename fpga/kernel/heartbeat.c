#include "astra/heartbeat.h"

int astra_heartbeat_init(astra_heartbeat_t *heartbeat, uint32_t now,
                         uint32_t interval, uint32_t on_mask)
{
    if (heartbeat == 0 || interval == 0u || (on_mask & ~0x3fu) != 0u)
        return -1;
    heartbeat->last_transition = now;
    heartbeat->interval = interval;
    heartbeat->on_mask = on_mask;
    heartbeat->phase = 0u;
    return 0;
}

int astra_heartbeat_poll(astra_heartbeat_t *heartbeat, uint32_t now,
                         uint32_t *led_mask)
{
    if (heartbeat == 0 || led_mask == 0 || heartbeat->interval == 0u)
        return -1;
    if ((uint32_t)(now - heartbeat->last_transition) < heartbeat->interval)
        return 0;

    heartbeat->last_transition = now;
    heartbeat->phase ^= 1u;
    *led_mask = heartbeat->phase != 0u ? heartbeat->on_mask : 0u;
    return 1;
}
