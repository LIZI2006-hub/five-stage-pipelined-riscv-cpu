#pragma once
#include <stdint.h>

char uart_get(void);
void uart_put(char c);
void print(const char *s);
void decimal(uint32_t n);
void hex32(uint32_t n);
void field(const char *name, unsigned width);
