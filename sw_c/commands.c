#include "commands.h"
#include "algorithms.h"
#include "led.h"
#include "mmio.h"
#include "performance.h"
#include "selftest.h"
#include "sevenseg.h"
#include "uart.h"

static int32_t values[16];

static int equal(const char *a, const char *b) {
    while (*a && *a == *b) { a++; b++; }
    return *a == *b;
}

static char *token(char **cursor) {
    char *p = *cursor;
    while (*p == ' ') p++;
    char *start = p;
    while (*p && *p != ' ') p++;
    if (*p) *p++ = 0;
    *cursor = p;
    return start;
}

static int parse(char *s, int32_t *result) {
    int negative = *s == '-';
    if (*s == '+' || negative) s++;
    if (!*s) return 0;
    uint32_t n = 0;
    while (*s) {
        unsigned digit = *s++ - '0';
        if (digit > 9 || n > 214748364u ||
            (n == 214748364u && digit > 7u + negative)) return 0;
        n = 10*n + digit;
    }
    *result = (int32_t)(negative ? 0u-n : n);
    return 1;
}

static int algorithm(unsigned tag, char *args) {
    unsigned count = 0;
    char *s;
    while (*(s = token(&args))) {
        if (count == 16 || !parse(s, &values[count])) return 0;
        count++;
    }
    if (!count || (tag != SORT && (count != 1 ||
        (unsigned)values[0] > (tag == FIB ? 47u : 65535u)))) return 0;

    PERF_CTRL = tag;
    __asm__ volatile ("" ::: "memory");
    uint32_t result = compute(tag, values, count);
    __asm__ volatile ("" : : "r"(result) : "memory");
    PERF_CTRL = 0;
    print("RESULT = ");
    if (tag != SORT) {
        decimal(result);
        display_number(result);
    } else {
        for (unsigned i = 0; i < count; i++) {
            if (i) uart_put(' ');
            int32_t v = values[i];
            if (v < 0) uart_put('-');
            decimal(v < 0 ? 0u-(uint32_t)v : (uint32_t)v);
        }
    }
    return 1;
}


static int peripheral(const char *s, unsigned len) {
    if (len == 2 && s[1] == 'C') {
        display_clear();
        return 1;
    }
    if (len != 6) return 0;
    if (s[1] == 'D') {
        unsigned value = 0;
        for (unsigned i = 2; i < 6; i++) {
            unsigned digit = s[i]-'0';
            if (digit > 9) return 0;
            value = 10*value + digit;
        }
        display_number(value);
        return 1;
    }
    if (s[1] != 'L' || s[4] != '=' || (unsigned)(s[2]-'0') > 1 ||
        (unsigned)(s[3]-'0') > 9) return 0;
    return led_set(10*(s[2]-'0') + s[3]-'0', s[5]-'0');
}

int dispatch(char *line, unsigned len) {
    if (line[0] == '@') {
        if (!peripheral(line, len)) return 0;
        print("OK");
        return 1;
    }
    char *args = line;
    char *cmd = token(&args);
    for (unsigned id = FIB; id <= SORT; id++)
        if (equal(cmd, names[id])) return algorithm(id, args);
    if (equal(cmd, "TEST")) {
        char *group = token(&args);
        if (*token(&args)) return 0;
        for (unsigned id = FIRST_TEST; id <= LAST_TEST; id++) {
            if (equal(group, names[id])) { selftest(id); return 1; }
        }
        return 0;
    }
    if (*token(&args)) return 0;
    if (equal(cmd, "HELP"))
        print("FIB n   0..47\r\nSUM n   0..65535\r\nSORT n ...   1..16 signed int32\r\n"
              "SELFTEST   detailed report\r\nTEST ALU | MEM | BRANCH | FORWARD | HAZARD\r\n"
              "STATS   last algorithm or test, excluding UART\r\n"
              "FIB/SUM show last 4 digits on display.\r\n?  @L00=1  @L00=0  @L15=1  @D1234  @C");
    else if (equal(cmd, "STATS")) stats();
    else if (equal(cmd, "SELFTEST")) selftest(SELFTEST);
    else return 0;
    return 1;
}
