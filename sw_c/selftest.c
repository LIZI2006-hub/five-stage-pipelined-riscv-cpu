#include "selftest.h"
#include "performance.h"
#include "mmio.h"
#include "uart.h"
#include "listing.h"

typedef void test_fn(uint32_t *results, unsigned tag);
extern test_fn test_alu, test_mem, test_branch, test_forward, test_hazard;
extern const char link[];  // first instruction after the skipped ADDI

struct check { const char *name; uint32_t expected; };
static const struct check alu[] = {
    {"SRA x13",-4}, {"SRAI x14",-2}, {"SRL x15",0x3ffffffc}, {"SRLI x16",15},
    {"SLT x17",1}, {"SLTU x19",0}, {"SLTI x20",1}, {"SLTIU x21",0},
    {"ORI x22",11}, {"XOR x23",9}
};
static const struct check mem[] = {
    {"Base address",0x10280}, {"LB x13",-128}, {"LBU x14",128},
    {"LH x15",-32513}, {"LHU x16",33023}, {"LW x17",0x80ff8000}
};
static const struct check branch[] = {
    {"Flushed writes x13",0}, {"Branch errors x15",0},
    {"AUIPC + 8",(uintptr_t)link-4}, {"JAL link x14",(uintptr_t)link-4}
};
static const struct check forward[] = {
    {"Latest x11",12}, {"Double x12 (24)",24}, {"Two sources x13 (36)",36}
};
static const struct check hazard[] = {
    {"LW -> ADD x14 (42)",42}, {"LW -> SW -> LW x15",21}, {"LW -> BNE x16",1}
};

#define GROUP(id, label) {test_##id, listing_##label, id, sizeof(id)/sizeof(id[0])}
static const struct {
    test_fn *run;
    const char *listing;
    const struct check *checks;
    unsigned count;
} groups[] = {
    GROUP(alu, ALU), GROUP(mem, MEM), GROUP(branch, BRANCH),
    GROUP(forward, FORWARD), GROUP(hazard, HAZARD)
};

static int check(const char *name, uint32_t expected, uint32_t actual) {
    field(name, 21);
    hex32(expected);
    print("   ");
    hex32(actual);
    int ok = expected == actual;
    print(ok ? "   OK\r\n" : "   FAIL\r\n");
    return ok;
}

void selftest(unsigned tag) {
    unsigned first = tag == SELFTEST ? 0 : tag-FIRST_TEST;
    unsigned count = tag == SELFTEST ? 5 : 1;
    unsigned passed = 0;
    uint32_t base[5] = {0}, actual[10], delta[5];
    static const char *const metrics[] = {
        "Cycles=", "  Inst=", "  Stalls=", "  Fwd=", "  Redirects="
    };
    print("\r\n=== RV32I SELFTEST ===\r\nExpected / Actual in hex. Counters in decimal. UART excluded.\r\n");
    for (unsigned k = 0; k < count; k++) {
        unsigned j = first+k;
        print("\r\n[");
        print(names[FIRST_TEST+j]);
        print("]\r\n");
        print(groups[j].listing);
        groups[j].run(actual, k ? 0xffffffffu : tag);
        for (unsigned i = 0; i < 5; i++) {
            uint32_t now = MMIO(36 + 4*i);
            delta[i] = now - base[i];
            base[i] = now;
        }
        print("Check                Expected   Actual     Result\r\n");
        int ok = 1;
        for (unsigned i = 0; i < groups[j].count; i++) {
            const struct check *row = &groups[j].checks[i];
            ok &= check(row->name, row->expected, actual[i]);
        }
        if (j == 2) ok &= check("Redirects", 3, delta[4]);
        if (j == 3) {
            ok &= check("Load-use stalls", 0, delta[2]);
            ok &= check("Forwarded instr.", 4, delta[3]);
        }
        if (j == 4) ok &= check("Load-use stalls", 3, delta[2]);
        for (unsigned i = 0; i < 5; i++) {
            print(metrics[i]);
            decimal(delta[i]);
        }
        print(ok ? "\r\nStatus  PASS\r\n" : "\r\nStatus  FAIL\r\n");
        passed += ok;
    }
    print("\r\nGroups passed  ");
    decimal(passed);
    uart_put('/');
    decimal(count);
    print("\r\n");
    stats();
}
