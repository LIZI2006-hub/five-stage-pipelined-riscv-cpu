#include "uart.h"
#include "mmio.h"

char uart_get(void) {
    while (!(UART_STATUS & 2)) {}
    return (char)UART_DATA;
}

void uart_put(char c) {
    while (!(UART_STATUS & 1)) {}
    UART_DATA = (unsigned char)c;
}

void print(const char *s) {
    while (*s) uart_put(*s++);
}

void decimal(uint32_t n) {
    char buf[10];
    unsigned k = 0;
    do {
        buf[k++] = '0' + n % 10;
        n /= 10;
    } while (n);
    while (k) uart_put(buf[--k]);
}


void hex32(uint32_t n) {
    for (int shift = 28; shift >= 0; shift -= 4) {
        unsigned d = (n >> shift) & 15;
        uart_put(d < 10 ? '0'+d : 'A'+d-10);
    }
}

void field(const char *name, unsigned width) {
    unsigned i = 0;
    while (*name) { uart_put(*name++); i++; }
    while (i++ < width) uart_put(' ');
}
