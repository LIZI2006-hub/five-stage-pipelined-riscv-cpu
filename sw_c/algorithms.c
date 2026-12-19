#include "algorithms.h"
#include "performance.h"

uint32_t compute(unsigned tag, int32_t *values, unsigned count) {
    unsigned n = values[0];
    if (tag == FIB) {
        uint32_t a = 0, b = 1;
        while (n--) { uint32_t next = a+b; a = b; b = next; }
        return a;
    }
    if (tag == SUM) {
        uint32_t sum = 0;
        while (n) sum += n--;
        return sum;
    }
    for (unsigned end = count; end > 1; end--) {
        int changed = 0;
        for (unsigned j = 1; j < end; j++) {
            if (values[j-1] > values[j]) {
                int32_t tmp = values[j];
                values[j] = values[j-1];
                values[j-1] = tmp;
                changed = 1;
            }
        }
        if (!changed) break;
    }
    return 0;
}
