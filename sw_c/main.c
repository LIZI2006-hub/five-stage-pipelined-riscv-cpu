#include "commands.h"
#include "uart.h"

static char line[192];

int main(void) {
    unsigned len = 0;
    int overflow = 0;
    print("READY\r\n");
    for (;;) {
        char c = uart_get();
        if (!len && !overflow) {
            if (c == '?') { print("PONG\r\n"); continue; }
            if (c == '0' || c == '1') { print("ERR\r\n"); continue; }
        }
        if (c == '\r' || c == '\n') {
            if (!len && !overflow) continue;
            line[len] = 0;
            if (overflow || !dispatch(line, len)) print("ERR");
            print("\r\n");
            len = 0;
            overflow = 0;
        } else if (len && line[0] == '@' && c == '@') {
            len = 1;
            overflow = 0;
        } else if (c == 8 || c == 127) {
            if (len) len--;
        } else if (!overflow) {
            if (c >= 'a' && c <= 'z') c -= 'a'-'A';
            if (c == '\t') c = ' ';
            if (!c || len == sizeof(line)-1) overflow = 1;
            else line[len++] = c;
        }
    }
}
