/* Proves that the engine links, and gives emulate.py a program to run. */
#include <stdio.h>
#include "../scale.h"
static void log_line(const char *line) { puts(line); }
int main(int argc, char **argv) {
    if (argc < 2) return (int)scale_selftest_crypto();
    scale_set_log(log_line);
    char *report = scale_selftest();
    puts(report);
    scale_free(report);
    if (!scale_start(argv[1])) return 1;
    char *status = scale_status();
    puts(status);
    scale_free(status);
    scale_stop();
    return 0;
}
