#pragma once
#include <stdint.h>

enum { FIB = 1, SUM, SORT, SELFTEST, FIRST_TEST, LAST_TEST = FIRST_TEST+4 };
extern const char *const names[];
void stats(void);
