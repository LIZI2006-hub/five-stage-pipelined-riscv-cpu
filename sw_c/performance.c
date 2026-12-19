#include "performance.h"
#include "uart.h"
#include "mmio.h"

const char *const names[] = {
    "", "FIB", "SUM", "SORT", "SELFTEST", "ALU", "MEM", "BRANCH", "FORWARD", "HAZARD"
};

static void ratio(uint32_t a, uint32_t b) {
    if (!b) { print("-"); return; }
    uint32_t v = (a*100 + b/2) / b;
    decimal(v/100);
    uart_put('.');
    uart_put('0' + v/10%10);
    uart_put('0' + v%10);
}


static void metric(const char *key, uint32_t value) {
    field(key, 24);
    decimal(value);
    print("\r\n");
}

void stats(void) {
    unsigned tag = PERF_CTRL;
    if (!tag || tag > LAST_TEST) {
        print("No sample. Run FIB, SUM, SORT, SELFTEST or TEST first.");
        return;
    }
    print("--- PIPELINE STATS / ");
    if (tag >= FIRST_TEST) print("TEST ");
    print(names[tag]);
    print(" ---\r\n");
    uint32_t c = PERF_CYCLES, i = PERF_INST;
    metric("Cycles", c);
    metric("Instructions", i);
    metric("Load-use stalls", PERF_STALL);
    metric("Forwarded instructions", PERF_FWD);
    metric("Redirects", PERF_REDIRECT);
    field("CPI", 24);
    ratio(c, i);
    print("\r\n");
    field("IPC", 24);
    ratio(i, c);
}
