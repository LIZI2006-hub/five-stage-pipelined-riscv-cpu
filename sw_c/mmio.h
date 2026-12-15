#pragma once
#include <stdint.h>

#define MMIO(offset) (*(volatile uint32_t *)(0x40000000u + (offset)))
#define UART_DATA MMIO(0)
#define UART_STATUS MMIO(4)
#define LEDS MMIO(12)
#define DISPLAY MMIO(16)
#define PERF_CTRL MMIO(32)
#define PERF_CYCLES MMIO(36)
#define PERF_INST MMIO(40)
#define PERF_STALL MMIO(44)
#define PERF_FWD MMIO(48)
#define PERF_REDIRECT MMIO(52)
