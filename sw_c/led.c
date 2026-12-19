#include "led.h"
#include "mmio.h"

int led_set(unsigned index, unsigned state) {
    if (index >= 16 || state > 1) return 0;
    uint32_t mask = 1u << index;
    LEDS = state ? LEDS | mask : LEDS & ~mask;
    return 1;
}
