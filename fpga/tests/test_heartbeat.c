#include "astra/heartbeat.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>

int main(void)
{
    astra_heartbeat_t heartbeat;
    uint32_t mask = 0xffffffffu;

    assert(astra_heartbeat_init(&heartbeat, 100u, 50u, 0x20u) == 0);
    assert(astra_heartbeat_poll(&heartbeat, 149u, &mask) == 0);
    assert(mask == 0xffffffffu);
    assert(astra_heartbeat_poll(&heartbeat, 150u, &mask) == 1);
    assert(mask == 0x20u);
    assert(astra_heartbeat_poll(&heartbeat, 199u, &mask) == 0);
    assert(astra_heartbeat_poll(&heartbeat, 200u, &mask) == 1);
    assert(mask == 0u);

    assert(astra_heartbeat_init(&heartbeat, 0xfffffff0u, 32u, 0x01u) == 0);
    assert(astra_heartbeat_poll(&heartbeat, 0x0000000fu, &mask) == 0);
    assert(astra_heartbeat_poll(&heartbeat, 0x00000010u, &mask) == 1);
    assert(mask == 0x01u);

    assert(astra_heartbeat_init(0, 0u, 1u, 1u) == -1);
    assert(astra_heartbeat_init(&heartbeat, 0u, 0u, 1u) == -1);
    assert(astra_heartbeat_init(&heartbeat, 0u, 1u, 0x40u) == -1);
    assert(astra_heartbeat_poll(0, 0u, &mask) == -1);
    assert(astra_heartbeat_poll(&heartbeat, 0u, 0) == -1);

    puts("ASTRA heartbeat tests: PASS");
    return 0;
}
