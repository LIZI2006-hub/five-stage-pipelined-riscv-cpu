#include "mmio.h"
#include "sevenseg.h"

void display_number(uint32_t n) {
    uint32_t digits = 0x10000;
    for (unsigned shift = 0; shift < 16; shift += 4) {
        digits |= (n % 10) << shift;
        n /= 10;
    }
    DISPLAY = digits;
}

void display_clear(void) {
    DISPLAY = 0;
}
