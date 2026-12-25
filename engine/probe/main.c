/* Command-line probe: scale-probe <key file> <auth key> <control url> */
#include <stdio.h>
unsigned scale_probe(const char *key_file, const char *auth_key, const char *control_url);
int main(int argc, char **argv) {
    if (argc != 4) return 2;
    unsigned a = scale_probe(argv[1], argv[2], argv[3]);
    printf("%u.%u.%u.%u\n", a >> 24, a >> 16 & 255, a >> 8 & 255, a & 255);
    return a == 0;
}
