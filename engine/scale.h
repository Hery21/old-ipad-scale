// The engine's C interface. All functions may be called from any thread. Free returned text with scale_free.
#pragma once
#include <stdbool.h>
#include <stdint.h>

// Join the tailnet and keep it joined, replacing a node that already runs. Blocks for up to a second.
// `settings` is JSON: {"key_file": path, "control_url": "https://...", "hostname": name, "proxy_port": number,
//                      "auth_key": text or null,
//                      "bridges": [{"port": on 127.0.0.1, "host": a peer, "to": its port}], or none}. False if it could not even begin.
bool scale_start(const char *settings);
void scale_stop(void);

// JSON: {"state": "stopped" | "connecting" | "needs_login" | "running" | "failed", "message", "login_url",
//        "address", "name", "peers": [{"name", "full_name", "address", "online",
//        "last_seen": seconds since 1970, or null}]}
char *scale_status(void);

// Text, one line per check. "FAIL" starts the lines of the ones that failed. Takes up to a few seconds on an
// iPad 3, and 20 more for each check that hangs.
char *scale_selftest(void);
// The cryptography only. 0 is good; otherwise one bit per failed check.
uint32_t scale_selftest_crypto(void);

void scale_free(char *text);
void scale_set_log(void (*log)(const char *line));
